# Real-Time Data & the WOW Free Service

**Goal:** use real-time flight data to deliver a free experience no competitor offers — and that the airlines themselves don't bother to give you.

---

## 0. The insight that changes everything

There are **two ways to sit together**, and every competitor only sells you the hard one:

1. **Grab free adjacent seats** that nobody has taken yet — at online check-in, for **€0**. (Often no swap needed at all.)
2. **Swap** with another passenger.

Paid apps (Seateroo, SeatSwapr) only do #2 — because their business model *is* the swap transaction. **We're free**, so we happily show you #1 first. Real-time seat-availability data makes this possible.

> **Our WOW promise:** "Don't pay, don't even ask anyone — these two seats next to your partner are free right now. Grab them at check-in." That single feature beats the entire paid-swap category.

---

## 1. Real-time data sources (what's free, what each gives)

| Source | Real-time? | Gives us | Free tier | Use for |
|---|---|---|---|---|
| **AeroDataBox** | ✅ live + **PUSH webhooks** | flight status, **delay, gate, aircraft type & changes**, dep/arr times | Creating webhook subs is **free**; pay per alert (1 credit/alert); subs never expire | Live status, **aircraft-swap alerts**, smart timing pushes |
| **AviationStack** | ✅ live JSON | real-time flight status, delay, gate | **100 calls/mo free** | Backup status / low-volume |
| **Amadeus SeatMap Display** | ✅ real-time seat availability **+ prices** | which seats are free/taken, paid-seat info | **Free self-service tier** (quota) — needs a flight-offer/order context | **Free-seat finder** (primary) |
| **Seat-availability checkers** (AwardFares-style, airline "manage booking", dummy bookings) | ~live (best within 24h of departure) | color-coded free/occupied/blocked seats | free to view | **Free-seat finder** (fallback) + crowd-source seed |
| **OpenFlights dataset** | static | airports, airlines, routes | free forever | autocomplete, reference |
| **Supabase Realtime** | ✅ websockets/presence | our own live "who's on this flight" | free tier | **Live Flight Lobby** + instant match alerts |

**Important caveat (be honest in the UI):** public seat maps show only *selected* seats — many passengers haven't picked yet, so "free now" ≠ "guaranteed empty." We label availability as **live estimate**, refreshed, most accurate < 24h before departure. Fare-class counts are the only exact measure (paid) — out of scope for MVP.

---

## 2. The WOW free features (and how each beats competitors)

1. **🟢 Free-Seat Finder** — highlight free adjacent seats on the live map: *"Grab 22E + 22F — free, €0."* No swap, no payment. **Nobody free does this.**
2. **📡 Live Flight Lobby** (Supabase Realtime) — *"7 travelers from your flight are here. 2 are regrouping, 4 offered to help."* Live presence + instant match alerts. Social proof solves our liquidity problem.
3. **✈️ Aircraft-Swap Intelligence** — low-cost carriers swap aircraft constantly (e.g. 737-800 ↔ MAX 8200). A webhook detects the change, **auto-re-renders the correct seat map**, and alerts you. Pure utility no swap app offers.
4. **⏰ Smart Timing Engine** — push at the *exact* right moment: "Check-in just opened (T-48h) — grab free seats now", "Gate B12", "Boarding — show your swap card." Powered by AeroDataBox webhooks.
5. **🟦 Live Status Companion** — gate, on-time/delay, boarding countdown. Real utility that keeps the app open and trusted (a reason to return, not just a one-shot tool).
6. **🌍 Crowd-Sourced Live Map** — users tap "this seat is free/taken"; data improves for everyone. Network effect, **zero API cost**, gets better the more we grow.

**Why we win the trend:** airlines and tools are all moving to real-time/personalization (AeroLOPA is adding seat heatmaps, peer ratings and forums in 2026; SeatMap.app / SeatCompare.ai emerging; KLM's "Meet & Seat" proved social seating). They're building *information* tools. We build the **free outcome**: actually sitting together. That's the gap.

---

## 3. Real-time architecture (free-tier first)

```
                ┌─────────────────────────────────────────────┐
   User enters  │   CLIENT (PWA)  — home search → app          │
   flight  ───▶ │   live map · lobby · status · nudges         │
                └───────▲───────────────────────┬──────────────┘
                        │ Realtime (websocket)   │ REST (cached)
                        │                        ▼
                ┌───────┴───────────┐   ┌──────────────────────┐
                │ SUPABASE Realtime │   │ Edge Function:        │
                │ presence + match  │   │ flight-lookup (cache) │
                └───────▲───────────┘   │ seat-availability     │
                        │               └─────────▲────────────┘
        webhook ingest  │                         │ on cache-miss
                ┌───────┴───────────┐   ┌──────────┴───────────┐
                │ Edge Fn: alert-in │◀──│ AeroDataBox / Amadeus│
                │ (gate/aircraft/   │   │ (real-time + webhook)│
                │  delay) broadcast │   └──────────────────────┘
                └───────────────────┘
```

**Flow:** client opens a flight → `flight-lookup` returns cached/real-time data → client joins the Supabase Realtime channel for that flight (the lobby) → we subscribe to an AeroDataBox webhook **only for flights that have active users and are near departure** → incoming alerts hit `alert-in`, update the cache, and broadcast to everyone in the lobby instantly.

**Cost control (stays ~free at MVP):**
- Subscribe to webhooks **only** for flights with ≥1 active user, and only inside a departure window (e.g. T-48h → arrival).
- Cache every API read in Postgres (1 paid call per flight/date max).
- Crowd-sourced seat data costs nothing and improves coverage.
- Disable webhook retries by default; monitor credit balance.

---

## 4. Roadmap (ship the WOW fast)

- **Phase 1 — "Live read-only WOW" (cheap, high impact):**
  Live status banner + **Free-Seat Finder** + aircraft-type detection. Uses read APIs + cache only. This alone is shippable and beats the category. *(Demo: `app-live.html`.)*
- **Phase 2 — Real-time social:**
  Supabase Realtime **Live Flight Lobby** + instant match alerts + crowd-sourced seat map.
- **Phase 3 — Push timing engine:**
  AeroDataBox webhooks → check-in / gate / boarding / aircraft-change push (web push + email). Native apps if numbers justify.

---

## 5. Competitor gap (one line each)

- **Seateroo / SeatSwapr / upseated** — paid, transactional, US-centric, mostly dormant; swap-only, no real-time social, no free-seat finder.
- **AeroLOPA / SeatMap.app / SeatCompare.ai** — *information* tools (ratings, heatmaps), not reunification; no lobby, no action.
- **KLM Meet & Seat / SeatID** — airline-locked social seating; not a free cross-airline reunifier.
- **Airlines' own tools** — the ones that *created* the problem; manual, inconsistent, paywalled.

**Us:** free · real-time lobby · free-seat finder · timing intelligence · aircraft-swap aware · multilingual · EU low-cost first · cause-driven. **No one combines these.**

---

## Sources
- [AeroDataBox Flight Alert / PUSH API (2026)](https://aerodatabox.com/flight-alert-api-2026/) · [AeroDataBox](https://aerodatabox.com/)
- [AviationStack pricing / free real-time](https://aviationstack.com/pricing)
- [Amadeus SeatMap Display API](https://developers.amadeus.com/self-service/category/flights/api-doc/seatmap-display)
- [Best Flight APIs 2026 — free tiers](https://thunderbit.com/blog/best-flight-api-with-free-tiers)
- [Flight seat availability checker — AwardFares](https://awardfares.com/blog/seatmaps/) · [SeatGuru alternatives 2026](https://awardfares.com/blog/seatguru-alternatives/)
- [Social seating (KLM Meet & Seat, SeatID)](https://en.wikipedia.org/wiki/Social_seating)
- [2026 hidden fees / family seating trends](https://www.thetraveler.org/hidden-fees-loom-over-2026s-flight-booking-boom/)
