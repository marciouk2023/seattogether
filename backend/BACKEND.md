# SeatTogether — Backend Architecture

> **What it is:** a FREE app that reunites travelers who were split up by the
> airline because they did not pay for seat selection. First targets:
> **Ryanair** and **Wizz Air** (Europe).
>
> **Who this doc is for:** the founder (non-technical) and any developer who
> joins. It explains *what* the backend does, *why* each choice was made, and
> *how* to deploy it on free tiers.

---

## 1. System overview

SeatTogether is built entirely on **Supabase** (one product that bundles a
Postgres database, user login, realtime updates, serverless functions, and file
storage) plus a **static / PWA frontend** hosted on **Vercel**. Both have
generous free tiers. There are no servers to manage.

The core idea in one sentence: when several people on the same flight got
scattered seats, the app shows them an anonymous "lobby" for that flight and
helps them arrange voluntary seat swaps so families and friends sit together.

### Building blocks

| Piece | Supabase product | What it does |
|---|---|---|
| Database | Postgres | Stores waitlist, profiles, flights cache, groups, seats, swaps, matches. |
| Login | Auth (email magic-link) | Passwordless sign-in. No passwords to store or leak. |
| Live updates | Realtime | The "flight lobby" updates instantly when someone joins or swaps. |
| Serverless code | Edge Functions (Deno/TS) | `flight-lookup` resolves a flight number + date and hides API keys. |
| Files | Storage | (Later) optional boarding-pass screenshot for OCR. Not used in MVP. |
| Security | Row Level Security (RLS) | Database-enforced rules so users only see their own data + the anon lobby. |

### Architecture diagram (ASCII)

```
                        ┌──────────────────────────────────────┐
                        │   Frontend (PWA / static, Vercel)     │
                        │   later: Next.js                      │
                        │   i18n: EN PT ES IT PL RO DE FR        │
                        └───────────────┬──────────────────────┘
                                        │  HTTPS (supabase-js)
            ┌───────────────────────────┼───────────────────────────┐
            │                           │                           │
            ▼                           ▼                           ▼
   ┌─────────────────┐       ┌────────────────────┐      ┌────────────────────┐
   │  Supabase Auth  │       │ Supabase Realtime  │      │  Edge Function     │
   │ (magic-link)    │       │  (flight lobby)    │      │  flight-lookup     │
   └────────┬────────┘       └─────────┬──────────┘      └─────────┬──────────┘
            │                          │                           │
            │                          │           cache miss only │
            ▼                          ▼                           ▼
   ┌──────────────────────────────────────────────┐     ┌────────────────────┐
   │            Postgres (Supabase)                │     │  AeroDataBox API    │
   │  waitlist · profiles                          │◄────┤  (RapidAPI, free-   │
   │  airports · airlines  (OpenFlights, free)     │     │   mium) primary     │
   │  flights (CACHE)  · seat_templates (hardcoded)│     └────────────────────┘
   │  flight_groups · seat_assignments             │        Amadeus / Aviation
   │  swap_requests · matches                      │        Stack = alternatives
   │  + Row Level Security on every table          │
   └──────────────────────────────────────────────┘
```

---

## 2. End-to-end data flow

**"User enters flight → lookup/cache → seat map → lobby → match → swap card"**

1. **Enter flight.** User types a flight number (e.g. `FR1234`) and a date.
   Airline/airport autocomplete is powered by the free **OpenFlights** tables
   already in Postgres — no API call.

2. **Lookup / cache.** The client calls the `flight-lookup` Edge Function.
   - It first checks the `flights` table. **Cache hit → instant, $0.**
   - **Cache miss →** it calls **AeroDataBox** once, normalizes the result,
     maps the aircraft type to a `seatmap_key`, and **saves the row** so the
     same flight+date is never fetched again.
   - **No API key or failure →** it returns a `fallback: "manual"` flag and the
     client asks the user to pick airline + aircraft by hand. The app still works.

3. **Render seat map.** The `seatmap_key` (e.g. `b738_189`) points at a
   **hardcoded cabin template** in `seat_templates` (rows × 3-3 columns). The
   client draws the cabin entirely on the device — no seat-map API, ever.

4. **Join the flight lobby.** The user creates a `flight_group` (their party
   size, "we want to sit together" intent, a note) and adds their current
   `seat_assignments` (e.g. `12A = "Me"`, `30F = "Wife"`). Via Realtime they
   now see an **anonymized lobby**: other groups' seats and intent on the same
   flight — but **not** their names or emails.

5. **Match.** When a user wants better seats, they post a `swap_request`
   ("I hold 30F, I want to be near 12A"). The **matching engine** (`find_matches`)
   pairs mutually-beneficial requests into a `match` and ranks them by how much
   "togetherness" they create.

6. **Swap card.** Each side sees a **swap card**: "You give up 30F, they give up
   12B — both families end up together." When **both tap Accept**, the match
   flips to `agreed`. The app then shows simple instructions to perform the swap
   (politely ask the cabin crew / do it onboard). **SeatTogether never sells or
   moves a seat itself — swaps are 100% voluntary between passengers.**

---

## 3. Flight data: free-tier strategy

### 3.1 Reference data — OpenFlights (free forever, offline)

Airports and airlines come from the free, downloadable **OpenFlights** dataset,
loaded once into the `airports` and `airlines` tables. This gives instant,
offline, free autocomplete and code lookups (FR = Ryanair, W6 = Wizz Air).
Source: <https://github.com/jpatokal/openflights/tree/master/data>.

### 3.2 Live flight-number lookup — comparison

We need to turn `FR1234 + date` into route, times, and **aircraft type** (which
decides the seat map). Comparison of free-tier options:

| Provider | Free tier | Returns aircraft type? | Notes | Verdict |
|---|---|---|---|---|
| **AeroDataBox** (RapidAPI) | Freemium, small free quota, cheap paid tiers | **Yes** (model) | Simple `/flights/number/{no}/{date}` endpoint; good EU coverage. | **PRIMARY — recommended.** |
| **Amadeus Self-Service** | Generous free sandbox | Partial (schedule APIs) | Powerful but more setup (OAuth, multiple endpoints). | Alternative / future. |
| **AviationStack** | 100 calls/month free | Limited on free plan | Tiny quota; fine only as a backstop. | Backstop. |
| **Manual entry** | Free, unlimited | User-supplied | Always available. Zero budget still works. | **Mandatory fallback.** |

**Recommendation:** use **AeroDataBox as primary** (it returns aircraft type in
one call, which is exactly what we need), keep **Amadeus** and **AviationStack**
as drop-in alternatives, and **always** offer **manual entry** so the product
runs at zero API cost if needed.

### 3.3 Caching strategy (the cost control)

> **Every lookup is cached in the `flights` table; each (flight number, date) is
> fetched from a paid API at most once, then read for free forever.**

A `UNIQUE (flight_iata, flight_date)` index guarantees one cache row per flight.
The Edge Function checks the cache before any API call and upserts on miss. API
keys live only inside the Edge Function (`Deno.env`), never in the browser.

### 3.4 Seat maps — the big cost-saving insight

> **We buy NO seat-map API.** Ryanair and Wizz fly only a handful of
> **single-aisle, 3-3** narrow-bodies. About **five hardcoded cabin templates
> cover ~100% of both fleets.**

| `seatmap_key` | Aircraft | Seats | Airline |
|---|---|---|---|
| `b738_189` | Boeing 737-800 | 189 (33 rows, 3-3) | Ryanair |
| `b38m_197` | Boeing 737 MAX 8200 | 197 (3-3) | Ryanair |
| `a20n_186` | Airbus A320neo | 186 (3-3) | Wizz Air |
| `a21n_239` | Airbus A321neo | 239 (40 rows, 3-3) | Wizz Air |
| `a21c_230` | Airbus A321ceo | 230 (3-3) | Wizz Air |

The Edge Function maps the API's aircraft string to one of these keys; the
client renders rows × `A B C | D E F` from `seat_templates`. Unknown types fall
back to a 3-3 layout or manual cabin pick. This single decision removes the most
expensive third-party dependency in the whole product.

---

## 4. Matching engine (in plain language)

Think of a flight as a room full of strangers who each hold a seat. Some want to
move closer to their own party. The engine finds **win–win trades**.

1. **Collect requests.** Every open `swap_request` says: *"I hold seat X and I
   want to be near seat Y (where my family is)."*
2. **Find mutual fits (simple A↔B swap).** If party A wants to be near a seat
   that party B is sitting in, **and** B wants to be near A's seat, then A and B
   swapping makes **both** happier. The `find_matches(flight_id)` SQL function
   detects exactly this case and creates a `proposed` match.
3. **Score it.** Each match gets a `score` = how much "togetherness" is gained.
   The UI shows the best proposals first.
4. **Chains (advanced).** Sometimes nobody can swap 1-for-1, but a **chain**
   works: A→B→C→A, where each step moves everyone closer. Each link is a
   `match` row sharing one `chain_id`. The 2-party case is handled in SQL for
   speed; longer chains are computed in the Edge Function as a small graph walk
   and written as a multi-link chain. A chain only executes if **everyone** in
   it accepts.
5. **Agreement.** A match needs **both** sides to tap Accept (`agreed_a` and
   `agreed_b`). A database trigger flips status to `agreed` automatically; a
   chain becomes actionable only when all its links are `agreed`.

No seat is ever changed automatically — the app just produces the **plan**;
passengers (or cabin crew) perform the actual swap.

---

## 5. Realtime "flight lobby"

Each flight has a lobby: the live, anonymized view of who is on it and what they
want. It is powered by **Supabase Realtime**, which streams database changes to
subscribed clients.

- The client subscribes to changes on `flight_groups`, `seat_assignments`, and
  `swap_requests` **filtered by `flight_id`**.
- When anyone joins, updates a seat, or posts a swap request, every other person
  in that lobby sees it **instantly** — no refresh.
- **Privacy by design:** RLS lets a user read other rows **only on a flight they
  are also in**, and the client selects only anonymized fields (seat, party
  size, intent). No email is ever exposed (emails live in `auth.users`, which is
  not client-readable); `display_name` is optional and opt-in.

---

## 6. Internationalization (i18n)

The product ships in **EN, PT, ES, IT, PL, RO, DE, FR**.

- **Backend stores a `language`** on `profiles` and `waitlist` (BCP-47 short
  code) so emails and server messages can be localized later.
- **User-generated content is deliberately tiny** (relationship labels like
  "Me/Wife/Child", a short note). So **almost all i18n lives in the client**
  (translation JSON files). This keeps the backend simple and language-neutral.
- Reference data (airports/airlines) uses neutral codes; city names display in
  the client's chosen language where available.

---

## 7. Security, RLS & privacy (LGPD / GDPR)

**Data-minimization first.** We store the least we can: an email for login, an
optional display name, party labels (not real names), seats, and intent.

- **Magic-link auth** → no passwords stored.
- **Row Level Security on every table.** Highlights:
  - `waitlist`: anyone may **insert** their email; **nobody may read** it
    (exports happen via the service role from the dashboard).
  - `profiles`: a user reads/updates **only their own** profile.
  - `airports` / `airlines` / `seat_templates`: world-readable reference data.
  - `flights`: authenticated users **read** the cache; **writes** happen only
    via the Edge Function (service role).
  - `flight_groups`, `seat_assignments`, `swap_requests`: full control of your
    **own** rows; **read others only on a shared flight**, anonymized.
  - `matches`: visible/actionable only to the **two parties** involved.
- **Identity stays private.** The lobby shows seats + intent, never email. Email
  is in `auth.users`, which clients cannot query. `display_name` is opt-in.
- **Consent** is explicit (`waitlist.consent`); legal basis recorded.
- **Right to erasure:** deleting the auth user cascades to all their rows
  (`on delete cascade`), satisfying GDPR/LGPD deletion.
- **Legal stance:** SeatTogether **never sells seats**; all swaps are
  **voluntary** arrangements between passengers. We are a coordination tool, not
  a reseller, and we do not bypass airline pricing.

---

## 8. Free-tier cost estimate

| Item | Free tier | Expected MVP usage | Cost |
|---|---|---|---|
| Supabase (DB, Auth, Realtime, Functions, Storage) | Free project | Thousands of users, small rows | **$0** |
| Vercel (frontend) | Hobby | Static/PWA | **$0** |
| OpenFlights data | Public download | One-time import | **$0** |
| Seat maps | Hardcoded templates | All Ryanair/Wizz flights | **$0** |
| Flight lookups (AeroDataBox) | Freemium quota | 1 call per **unique** flight+date (cached forever) | **$0 → a few €** at scale |

Because each flight is fetched once and reused, lookup cost grows with the
number of **distinct flights**, not users. With manual fallback enabled, the
**floor is $0**.

---

## 9. Deployment steps

> Goal: a working backend in well under an hour.

1. **Create a Supabase project** (free tier). Note the **Project URL** and keys.
2. **Apply the schema.** Open the SQL editor and run `schema.sql` (it creates
   tables, RLS policies, triggers, seat templates, and the matching function).
   It is idempotent — safe to re-run.
3. **Import OpenFlights reference data.**
   - Download `airports.dat` and `airlines.dat` from the OpenFlights repo.
   - Use the Supabase dashboard **Table Editor → Import CSV** into `airports`
     and `airlines` (map columns by position; OpenFlights uses `\N` for nulls),
     or `psql \copy` per the comments in `schema.sql`.
4. **Enable Auth.** Turn on **Email (magic-link)** in Authentication settings;
   add your site URL to the allowed redirect URLs.
5. **Deploy the Edge Function.**
   ```bash
   supabase functions deploy flight-lookup
   ```
6. **Set secrets** (API key + the function reads URL/service key automatically):
   ```bash
   supabase secrets set AERODATABOX_KEY="your_rapidapi_key"
   ```
   Skip this and the function returns the manual fallback — the app still works.
7. **Enable Realtime** on `flight_groups`, `seat_assignments`, `swap_requests`
   (Database → Replication).
8. **Wire the frontend** with the `supabase-js` client using the **anon** key
   only (never the service key in the browser). Deploy the PWA to Vercel.

---

## 10. Phased roadmap

| Phase | Theme | What ships |
|---|---|---|
| **1 — MVP** | Find your flight & seat map | Waitlist + auth, OpenFlights import, `flight-lookup` with cache + manual fallback, hardcoded seat-map rendering. **Free.** |
| **2 — Lobby & matching** | Reunite people | Realtime flight lobby, groups + seat assignments, swap requests, `find_matches`, swap cards, accept flow. |
| **3 — Apps & donations** | Reach & sustain | Native-feel PWA / app-store wrappers, push notifications ("a swap is available!"), optional **donations**, more airlines. |
| **4 — Freemium & B2B** | Monetize | Premium niceties (priority matching, alerts), and **B2B** offering for travel agencies / groups. Schema already leaves room (no payment assumptions baked in). |

---

### Appendix — files in this backend

| File | Purpose |
|---|---|
| `BACKEND.md` | This architecture document. |
| `schema.sql` | Full Postgres schema: tables, RLS, triggers, seat templates, matching function. |
| `flight-lookup.ts` | Supabase Edge Function: flight number + date → cached/normalized flight. |
