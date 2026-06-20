/* =========================================================================
 * SeatTogether — data layer
 * Thin wrapper around Supabase. If keys are not set in config.js, every call
 * falls back gracefully (sign-ups go to localStorage; flight lookup is skipped),
 * so the app always works — and goes live the moment you paste your keys.
 * ========================================================================= */
(function (global) {
  "use strict";

  var cfg = global.SEATTOGETHER_CONFIG || {};
  var configured = !!(cfg.SUPABASE_URL && cfg.SUPABASE_ANON_KEY);
  var client = null;

  function getClient() {
    if (client) return client;
    if (!configured || !global.supabase) return null;
    client = global.supabase.createClient(cfg.SUPABASE_URL, cfg.SUPABASE_ANON_KEY);
    return client;
  }

  // Save a waitlist sign-up. Inserts into the `waitlist` table when configured,
  // otherwise stores locally. Always resolves (never throws to the caller).
  async function saveWaitlist(rec) {
    rec = rec || {};
    var c = getClient();
    if (c) {
      try {
        var r = await c.from("waitlist").insert([{
          email: rec.email,
          language: rec.lang || null,
          source: rec.source || "app",
          consent: true
        }]);
        if (r.error) throw r.error;
        return { ok: true, mode: "supabase" };
      } catch (e) {
        console.warn("[SeatTogether] waitlist insert failed, using local fallback:", e.message || e);
      }
    }
    try {
      var list = JSON.parse(localStorage.getItem("seattogether_waitlist") || "[]");
      list.push(Object.assign({ at: new Date().toISOString() }, rec));
      localStorage.setItem("seattogether_waitlist", JSON.stringify(list));
    } catch (e) {}
    return { ok: true, mode: "local" };
  }

  // Look up a flight via the Edge Function (AeroDataBox). Returns the normalized
  // flight object (origin, destination, aircraft_type, seatmap_key, ...) or null.
  async function lookupFlight(flightNumber, date) {
    var c = getClient();
    if (!c || !flightNumber || !date) return null;
    try {
      var r = await c.functions.invoke(cfg.FLIGHT_LOOKUP_FN || "flight-lookup", {
        body: { flightNumber: flightNumber, date: date }
      });
      if (r.error) throw r.error;
      return r.data;
    } catch (e) {
      console.warn("[SeatTogether] flight lookup failed:", e.message || e);
      return null;
    }
  }

  global.STData = {
    configured: configured,
    saveWaitlist: saveWaitlist,
    lookupFlight: lookupFlight
  };

  if (!configured) {
    console.info("[SeatTogether] Running in DEMO mode — add Supabase keys in config.js to go live. See backend/SETUP.md");
  }
})(typeof window !== "undefined" ? window : this);
