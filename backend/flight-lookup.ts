// ============================================================================
// SeatTogether — flight-lookup Edge Function (Supabase / Deno)
// ============================================================================
// POST { "flightNumber": "FR1234", "date": "2026-07-15" }
//
// Flow:
//   1. Normalize input.
//   2. Look in the `flights` cache. HIT  -> return cached row (no API cost).
//   3. MISS -> if AERODATABOX_KEY is set, call AeroDataBox, normalize the
//      response, map aircraft type -> seatmap_key, UPSERT into `flights`,
//      and return it. Each (flight number, date) therefore hits the API at
//      most once.
//   4. No key / API failure -> return a graceful "manual fallback" response
//      so the client can ask the user to pick airline + aircraft by hand.
//
// Secrets (set with `supabase secrets set ...`):
//   SUPABASE_URL                 (auto-provided in the Edge runtime)
//   SUPABASE_SERVICE_ROLE_KEY    (auto-provided; bypasses RLS to write cache)
//   AERODATABOX_KEY              (your RapidAPI key for AeroDataBox; optional)
//
// Deploy:
//   supabase functions deploy flight-lookup --no-verify-jwt   (or with JWT)
// ============================================================================

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// ---- CORS ------------------------------------------------------------------
const corsHeaders = {
  "Access-Control-Allow-Origin": "*", // tighten to your domain in production
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

// ---- Aircraft type -> hardcoded seat-map template key ----------------------
// We do NOT use a paid seat-map API. Ryanair + Wizz fly only these 3-3 types.
// AeroDataBox / other sources may return many aliases for each type, so we
// match by substring against a small set of normalized keys.
const SEATMAP_RULES: Array<{ test: RegExp; key: string }> = [
  // Ryanair
  { test: /737.?max|max.?8|8200|b38m|737-?8200/i, key: "b38m_197" },
  { test: /737-?800|738\b|b738|737\b/i, key: "b738_189" },
  // Wizz Air
  { test: /a321.?neo|a21n|a321n/i, key: "a21n_239" },
  { test: /a321.?ceo|a321\b|a321-?200|a21c/i, key: "a21c_230" },
  { test: /a320.?neo|a20n|a320n/i, key: "a20n_186" },
  // A320ceo and unknowns fall back to a 3-3 layout (closest = A320neo map)
  { test: /a320\b|a320-?200|a32\b/i, key: "a20n_186" },
];

function mapAircraftToSeatmap(aircraft: string | null | undefined): string | null {
  if (!aircraft) return null;
  for (const rule of SEATMAP_RULES) {
    if (rule.test.test(aircraft)) return rule.key;
  }
  return null; // unknown -> client offers manual cabin pick
}

// ---- Input normalization ---------------------------------------------------
function normalizeFlightNumber(raw: string): string {
  return raw.toUpperCase().replace(/\s+/g, "");
}

function isValidDate(d: string): boolean {
  return /^\d{4}-\d{2}-\d{2}$/.test(d) && !isNaN(Date.parse(d));
}

// ---- AeroDataBox call (primary live source) --------------------------------
// Endpoint: GET /flights/number/{number}/{date}
// Host:     aerodatabox.p.rapidapi.com
interface NormalizedFlight {
  flight_iata: string;
  flight_icao: string | null;
  airline_iata: string | null;
  airline_name: string | null;
  flight_date: string;
  origin_iata: string | null;
  destination_iata: string | null;
  dep_time: string | null;
  arr_time: string | null;
  aircraft_type: string | null;
  seatmap_key: string | null;
  source: string;
}

async function fetchFromAeroDataBox(
  flightNumber: string,
  date: string,
  apiKey: string,
): Promise<NormalizedFlight | null> {
  const url =
    `https://aerodatabox.p.rapidapi.com/flights/number/${encodeURIComponent(flightNumber)}/${date}`;

  const res = await fetch(url, {
    headers: {
      "X-RapidAPI-Key": apiKey,
      "X-RapidAPI-Host": "aerodatabox.p.rapidapi.com",
    },
  });

  if (!res.ok) {
    // 404 = no such flight that day; anything else = upstream problem.
    return null;
  }

  const data = await res.json();
  // AeroDataBox returns an array of flight legs for the number+date.
  const leg = Array.isArray(data) ? data[0] : data?.[0] ?? data;
  if (!leg) return null;

  const aircraft =
    leg?.aircraft?.model ?? leg?.aircraft?.reg ?? leg?.aircraft ?? null;

  return {
    flight_iata: flightNumber,
    flight_icao: leg?.number?.icao ?? null,
    airline_iata: leg?.airline?.iata ?? null,
    airline_name: leg?.airline?.name ?? null,
    flight_date: date,
    origin_iata: leg?.departure?.airport?.iata ?? null,
    destination_iata: leg?.arrival?.airport?.iata ?? null,
    dep_time:
      leg?.departure?.scheduledTime?.utc ??
      leg?.departure?.scheduledTimeUtc ??
      null,
    arr_time:
      leg?.arrival?.scheduledTime?.utc ??
      leg?.arrival?.scheduledTimeUtc ??
      null,
    aircraft_type: typeof aircraft === "string" ? aircraft : null,
    seatmap_key: mapAircraftToSeatmap(
      typeof aircraft === "string" ? aircraft : null,
    ),
    source: "aerodatabox",
  };
}

// ---- Handler ---------------------------------------------------------------
Deno.serve(async (req: Request) => {
  // CORS preflight
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ error: "Method not allowed" }, 405);
  }

  // Parse + validate body
  let body: { flightNumber?: string; date?: string };
  try {
    body = await req.json();
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }

  if (!body.flightNumber || !body.date) {
    return json({ error: "flightNumber and date are required" }, 400);
  }
  const flightNumber = normalizeFlightNumber(body.flightNumber);
  const date = body.date;

  if (!/^[A-Z0-9]{3,8}$/.test(flightNumber)) {
    return json({ error: "Invalid flightNumber format" }, 400);
  }
  if (!isValidDate(date)) {
    return json({ error: "date must be YYYY-MM-DD" }, 400);
  }

  // Supabase admin client (service role -> bypasses RLS to read/write cache)
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false } },
  );

  // 1) CACHE CHECK -----------------------------------------------------------
  const { data: cached, error: cacheErr } = await supabase
    .from("flights")
    .select("*")
    .eq("flight_iata", flightNumber)
    .eq("flight_date", date)
    .maybeSingle();

  if (cacheErr) {
    return json({ error: "Cache read failed", detail: cacheErr.message }, 500);
  }
  if (cached) {
    return json({ flight: cached, cached: true, source: cached.source });
  }

  // 2) NO API KEY -> manual fallback ----------------------------------------
  const apiKey = Deno.env.get("AERODATABOX_KEY");
  if (!apiKey) {
    return json({
      flight: null,
      cached: false,
      fallback: "manual",
      message:
        "No live flight source configured. Ask the user to pick airline + aircraft manually.",
    });
  }

  // 3) LIVE LOOKUP -----------------------------------------------------------
  let normalized: NormalizedFlight | null = null;
  try {
    normalized = await fetchFromAeroDataBox(flightNumber, date, apiKey);
  } catch (e) {
    // network/parse error -> degrade gracefully to manual fallback
    return json({
      flight: null,
      cached: false,
      fallback: "manual",
      message: "Live lookup failed; use manual entry.",
      detail: String(e),
    });
  }

  if (!normalized) {
    return json({
      flight: null,
      cached: false,
      fallback: "manual",
      message: "Flight not found for that date; use manual entry.",
    });
  }

  // 4) UPSERT INTO CACHE (so we never pay for this flight+date again) --------
  const { data: upserted, error: upErr } = await supabase
    .from("flights")
    .upsert(normalized, { onConflict: "flight_iata,flight_date" })
    .select("*")
    .single();

  if (upErr) {
    // We still got the data — return it even if caching failed.
    return json({
      flight: normalized,
      cached: false,
      source: normalized.source,
      warning: "Lookup succeeded but cache write failed.",
      detail: upErr.message,
    });
  }

  return json({ flight: upserted, cached: false, source: upserted.source });
});
