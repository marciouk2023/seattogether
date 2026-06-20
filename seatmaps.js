/*
 * seatmaps.js — SeatTogether cabin templates + seat logic
 * ---------------------------------------------------------
 * The genius/cheap part of this product: Ryanair and Wizz Air fly an almost
 * uniform single-aisle 3-3 fleet, so a handful of templates covers ~100% of
 * their flights. No paid seat-map API needed. Maps are APPROXIMATE (exit-row
 * positions especially) and refined over time — good enough to diagnose
 * "you're split up" and generate the reunion kit.
 *
 * All these aircraft are 6-abreast: A B C | aisle | D E F
 */
(function (global) {
  "use strict";

  var SEATMAPS = {
    "ryanair-738": {
      airline: "Ryanair", aircraft: "Boeing 737-800", code: "738",
      rows: 33, cols: ["A", "B", "C", "D", "E", "F"], aisleAfter: "C",
      exitRows: [16, 17], seats: 189
    },
    "ryanair-max8200": {
      airline: "Ryanair", aircraft: "Boeing 737 MAX 8200", code: "7M8",
      rows: 35, cols: ["A", "B", "C", "D", "E", "F"], aisleAfter: "C",
      exitRows: [16, 17, 26, 27], seats: 197
    },
    "wizz-a320neo": {
      airline: "Wizz Air", aircraft: "Airbus A320neo", code: "32N",
      rows: 31, cols: ["A", "B", "C", "D", "E", "F"], aisleAfter: "C",
      exitRows: [10, 11], seats: 186
    },
    "wizz-a321neo": {
      airline: "Wizz Air", aircraft: "Airbus A321neo", code: "32Q",
      rows: 40, cols: ["A", "B", "C", "D", "E", "F"], aisleAfter: "C",
      exitRows: [25, 26], seats: 239
    },
    "wizz-a321ceo": {
      airline: "Wizz Air", aircraft: "Airbus A321ceo", code: "321",
      rows: 39, cols: ["A", "B", "C", "D", "E", "F"], aisleAfter: "C",
      exitRows: [25, 26], seats: 230
    }
  };

  // Map an airline choice to a sensible default template.
  // Starting with Ryanair + Wizz only. (Both fly single-aisle 3-3 narrowbodies.)
  var DEFAULT_BY_AIRLINE = {
    "ryanair": "ryanair-738",  // Boeing 737-800 / MAX
    "wizz": "wizz-a321neo",    // Airbus A320/A321neo
    "other": "ryanair-738"     // generic 3-3 fallback
  };

  // Map an IATA/ICAO aircraft hint (from a flight API) to a template key.
  function seatmapKeyFromAircraft(hint) {
    if (!hint) return null;
    var h = String(hint).toUpperCase();
    if (h.indexOf("MAX") > -1 || h.indexOf("8200") > -1 || h.indexOf("7M8") > -1) return "ryanair-max8200";
    if (h.indexOf("737") > -1 || h.indexOf("738") > -1 || h.indexOf("73H") > -1) return "ryanair-738";
    if (h.indexOf("A320") > -1 || h.indexOf("32N") > -1) return "wizz-a320neo";
    if (h.indexOf("A321NEO") > -1 || h.indexOf("32Q") > -1 || h.indexOf("321NEO") > -1) return "wizz-a321neo";
    if (h.indexOf("A321") > -1 || h.indexOf("321") > -1) return "wizz-a321ceo";
    return null;
  }

  // "12a" -> { row: 12, col: "A", raw: "12A" }  (returns null if invalid)
  function parseSeat(str) {
    if (!str) return null;
    var m = String(str).trim().toUpperCase().match(/^(\d{1,2})\s*([A-F])$/);
    if (!m) return null;
    return { row: parseInt(m[1], 10), col: m[2], raw: m[1] + m[2] };
  }

  function colIndex(col) { return ["A", "B", "C", "D", "E", "F"].indexOf(col); }
  function isWindow(col) { return col === "A" || col === "F"; }
  function isAisle(col) { return col === "C" || col === "D"; }
  function seatType(col) { return isWindow(col) ? "window" : isAisle(col) ? "aisle" : "middle"; }

  // Two seats are "together" if same row and horizontally adjacent.
  // C+D are adjacent but separated by the aisle (acceptable, flagged).
  function areAdjacent(a, b) {
    if (!a || !b || a.row !== b.row) return false;
    return Math.abs(colIndex(a.col) - colIndex(b.col)) === 1;
  }
  function acrossAisle(a, b) {
    return a && b && a.row === b.row &&
      ((a.col === "C" && b.col === "D") || (a.col === "D" && b.col === "C"));
  }

  // Diagnose a group's seats. Returns status + a human-friendly summary.
  function analyze(seatStrings, template) {
    var seats = (seatStrings || []).map(parseSeat).filter(Boolean);
    if (seats.length < 2) {
      return { ok: true, status: "single", seats: seats, message: "single" };
    }
    // Group fully together = every consecutive pair (sorted by row then col) adjacent.
    var sorted = seats.slice().sort(function (x, y) {
      return x.row - y.row || colIndex(x.col) - colIndex(y.col);
    });
    var together = true, anyAcrossAisle = false;
    for (var i = 1; i < sorted.length; i++) {
      if (!areAdjacent(sorted[i - 1], sorted[i])) { together = false; }
      if (acrossAisle(sorted[i - 1], sorted[i])) { anyAcrossAisle = true; }
    }
    // Max row distance = how badly they're scattered.
    var rowsList = seats.map(function (s) { return s.row; });
    var spread = Math.max.apply(null, rowsList) - Math.min.apply(null, rowsList);

    return {
      ok: together,
      status: together ? (anyAcrossAisle ? "together_aisle" : "together") : "split",
      seats: sorted,
      rowSpread: spread,
      suggestion: together ? null : suggestSwap(sorted)
    };
  }

  // Suggest the easiest trade: lead with an aisle/window seat (most attractive to offer).
  function suggestSwap(sortedSeats) {
    // Pick the seat that is the best "currency" to offer (aisle > window > middle),
    // and target sitting next to the first seat in the group.
    var anchor = sortedSeats[0];
    var best = sortedSeats[1] || sortedSeats[0];
    for (var i = 1; i < sortedSeats.length; i++) {
      var rank = { aisle: 2, window: 1, middle: 0 };
      if (rank[seatType(sortedSeats[i].col)] > rank[seatType(best.col)]) best = sortedSeats[i];
    }
    return {
      mySeat: best.raw,
      offer: seatType(best.col),
      targetSeat: anchor.raw
    };
  }

  global.SEATMAPS = SEATMAPS;
  global.SeatLogic = {
    SEATMAPS: SEATMAPS,
    DEFAULT_BY_AIRLINE: DEFAULT_BY_AIRLINE,
    seatmapKeyFromAircraft: seatmapKeyFromAircraft,
    parseSeat: parseSeat,
    colIndex: colIndex,
    isWindow: isWindow,
    isAisle: isAisle,
    seatType: seatType,
    areAdjacent: areAdjacent,
    analyze: analyze,
    suggestSwap: suggestSwap
  };
})(typeof window !== "undefined" ? window : this);
