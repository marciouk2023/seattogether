# Go Live — Setup (paste 2 keys, ~15 min)

The site already works in **demo mode** (sign-ups save to the browser). To capture real e-mails and enable live flight lookup, do this once.

---

## Part 1 — Supabase (real e-mail capture) · free · ~5 min

1. Go to **https://supabase.com** → sign up → **New project** (pick a name + password, free plan).
2. Wait ~2 min for it to provision.
3. Left menu → **SQL Editor** → **New query** → paste the entire contents of [`schema.sql`](schema.sql) → **Run**. (Creates `waitlist`, `flights`, `flight_groups`, etc. with security/RLS.)
4. Left menu → **Project Settings → API**. Copy two values:
   - **Project URL** (e.g. `https://abcd1234.supabase.co`)
   - **anon public** key
5. Open [`config.js`](../config.js) and paste them:
   ```js
   SUPABASE_URL: "https://abcd1234.supabase.co",
   SUPABASE_ANON_KEY: "eyJhbGciOi...the-anon-key...",
   ```
6. Done. Reload the app → sign-ups now land in Supabase (**Table Editor → waitlist**). Open the browser console: it should NOT say "DEMO mode".

---

## Part 2 — Live flight lookup (AeroDataBox) · free tier · ~10 min · optional

This auto-fills the aircraft type so the seat map is always correct (e.g. Ryanair 737-800 vs MAX swap).

1. **Get the API key:** go to **https://rapidapi.com** → search **AeroDataBox** → Subscribe to the **free/basic** plan → copy your `X-RapidAPI-Key`.
2. **Install the Supabase CLI** (one-time): `npm i -g supabase` then `supabase login`.
3. From the project root:
   ```bash
   supabase link --project-ref <your-project-ref>
   supabase secrets set AERODATABOX_KEY=<your-rapidapi-key>
   supabase functions deploy flight-lookup
   ```
   (The function code is in [`flight-lookup.ts`](flight-lookup.ts).)
4. Done. When someone arrives from the home search, the app calls the function, caches the result in the `flights` table, and renders the exact cabin.

> Cost control: every flight is cached after the first lookup, so the paid API is hit at most once per flight/date.

---

## Part 3 — Publish the site · free · ~3 min

Easiest: **Netlify Drop** (https://app.netlify.com/drop) or **Vercel** — drag the project folder in. Or connect a GitHub repo.

Files served: `index.html` (home), `app.html`, `app-live.html`, `seatmaps.js`, `i18n.js`, `config.js`, `data.js`.

---

## What's already wired for you
- `config.js` — paste-your-keys file (the only thing you edit).
- `data.js` — `STData.saveWaitlist()` and `STData.lookupFlight()` with automatic localStorage / no-op fallback.
- `app.html` — the notify form calls `STData.saveWaitlist()`; on arrival it calls `STData.lookupFlight()` to refine the seat map.
- `schema.sql` + `flight-lookup.ts` — ready to deploy.

**Next (Phase 2):** real-time Flight Lobby + free-seat finder (see [`../REALTIME-WOW.md`](../REALTIME-WOW.md)).
