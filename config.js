/* =========================================================================
 * SeatTogether — configuration
 * Paste your free keys below to go LIVE. Until then the app runs in demo mode
 * (sign-ups are stored locally in the browser). Full steps: backend/SETUP.md
 * ========================================================================= */
window.SEATTOGETHER_CONFIG = {
  // Supabase project "LowClaude" (org MSA) — waitlist capture is live here.
  SUPABASE_URL: "https://djrmsnijbiqxqyxnxgsy.supabase.co",
  SUPABASE_ANON_KEY: "sb_publishable_q-oJMW2yUq5V-dvSVs1lpQ_5jMtFixM", // publishable key — safe in the browser (RLS enforced)

  // Name of the deployed Edge Function that looks up flights (AeroDataBox) — not deployed yet
  FLIGHT_LOOKUP_FN: "flight-lookup"
};
