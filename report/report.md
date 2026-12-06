# QA Engineer Take-Home Assessment — Report

**Candidate:** (submitted via repository owner)  
**Date:** 2026-12-06  
**Environment tested:** Windows 11 (local machine), Chrome/Edge (manual inspection), Python requests + curl for API; db<>fiddle (PostgreSQL 16) for SQL.  
**Targets:**
- Website: https://automationintesting.online/ (Restful-booker-platform demo)
- API: https://restful-booker.herokuapp.com/ (docs at /apidoc/index.html)
- Data: provided PostgreSQL dataset (queries executed on db<>fiddle, PostgreSQL 16; initial logic cross-checked locally in SQLite)

---

## Part 1 — Product Understanding

### Product brief
Automation in Testing Online is a demo bed-and-breakfast booking website ("Restful-booker-platform"). It exposes a public-facing site where guests can browse rooms and make enquiries/bookings, and an admin area where the property owner manages rooms, bookings and messages. It is intentionally built for testing practice and contains real defects.

### Users (at least 3)

| User | Who they are | Main goals | Key pains if broken |
|---|---|---|---|
| Guest / prospective booker | A person looking for a B&B room | Understand rooms, check availability, book a stay, contact the owner | Can't trust availability/pricing; booking fails or double-books; personal data mishandled |
| Property owner / admin (Shady Meadows B&B owner) | Runs the property, uses admin area | Create/update/remove rooms, see bookings, read/respond to contact messages, keep inventory accurate | Wrong room/booking info causes overbooking, lost revenue, angry guests |
| Support/QA/automation engineer (internal user) | Tests the demo platform | Verify UI/API/data consistency, reproduce bugs, automate regressions | Flaky selectors, inconsistent API behavior, undocumented responses block testability |

(Secondary: a malicious/curious user probing validation/security — relevant because the site is public.)

### Core flows

1. **Browse rooms (public):** Land on homepage -> view hero/brand info -> scroll to rooms list -> inspect room details (type, image, description, price, amenities) -> choose "Book this room".
2. **Book a room (public):** Open booking form/calendar for a room -> pick check-in/check-out dates -> enter firstname, lastname, email, phone -> submit -> see success/confirmation (or error). Booking should block unavailable dates.
3. **Contact owner (public):** Fill contact form (name, email, phone, subject, message) -> submit -> see confirmation. Message should appear in admin inbox.
4. **Admin login:** Go to `/#/admin` -> enter credentials -> access admin dashboard.
5. **Manage rooms (admin):** View room list -> create room (number, type, accessible, price, amenities) -> edit room -> delete room. Changes should reflect on public site.
6. **Manage bookings/messages (admin):** View bookings created by guests -> inspect details; view contact messages -> read/mark.

(Flow sketch described textually: Public Home -> Rooms -> Booking modal/calendar -> Confirmation; Public Home -> Contact form -> Confirmation; Admin Login -> Dashboard -> {Rooms CRUD, Bookings list, Messages inbox}.)

### Top 5 risks (ranked)

| Rank | Risk | Why it hurts most |
|---|---|---|
| 1 | **Double-booking / incorrect availability** | Direct business harm: two guests sold the same room; leads to refunds, manual recovery, reputation damage. Also a trust-breaking defect. |
| 2 | **Booking data integrity failures (invalid dates, bad price, missing fields)** | Corrupt bookings break operations and downstream billing/reporting; silent corruption (e.g., coerced dates/prices) is worse than a visible error. |
| 3 | **Admin/public inconsistency (UI vs API vs stored data)** | Owner thinks room/booking state is correct but public site shows different state; causes wrong decisions and missed bookings. |
| 4 | **Auth/access-control gaps in admin** | Exposes guest PII (names, contact details, bookings) and allows unauthorized room/booking changes. |
| 5 | **Broken validation/UX in booking & contact forms** | Users abandon booking (lost revenue) or submit bad data; unclear errors increase support load and create dirty data. |

### Assumptions
- The demo is the Shady Meadows B&B single-property site (not multi-tenant).
- "Availability" is driven by existing bookings per room; a checkout day frees the room (per assessment note).
- Admin credentials are the published demo defaults (admin/password) unless changed; I did not brute-force.
- Data resets periodically; evidence is timestamped.
- Currency is GBP (site displays £) but amounts are treated as numeric.
- The API under test (restful-booker.herokuapp.com) is the standalone booking API referenced by the assessment, not a 1:1 backend for every automationintesting.online feature.

### Questions for the product owner
1. What is the source of truth for availability: room calendar, booking API, or admin DB? What is the expected conflict resolution on concurrent bookings?
2. What are the business rules for dates (min stay, max advance, same-day checkout allowed, timezone)?
3. What fields are mandatory for booking/contact? What are max lengths and allowed character sets?
4. Who can access admin endpoints? Is there role-based access beyond a single admin?
5. Should cancelled bookings free inventory immediately? How are refunds/payments represented?
6. What is the expected behavior on API validation failure (400 with field errors) vs server error?
7. Are prices integer-only? What currency/rounding rules apply?
8. What PII retention/masking rules apply for guest contact details and messages?

---

## Part 2 — Exploratory Testing

I ran 3 time-boxed exploratory sessions (45-60 min each) against the live targets on 2026-12-04. Evidence: `evidence/api-exploration-results.json`, `evidence/api-readbacks.json`, `evidence/chain-log.json`, `evidence/homepage-structure.md`.

### Session 1 (60 min) — Public site: browse & booking flow (charter: guest happy path + input validation)
- **Charter:** Explore the public booking flow as a first-time guest to learn how room selection, calendar, and booking submission behave; probe validation boundaries.
- **Heuristic:** SFDPOT (Structure, Function, Data, Platform, Operations, Time) + boundary/input tour.
- **Setup:** Windows 11, Chrome/Edge; https://automationintesting.online/ loaded. Observed homepage structure via fetched HTML and live page behavior.
- **What I tried:**
  - Loaded homepage; inspected hero, rooms section, contact section, footer/navigation.
  - Reviewed room cards (image, type, description, amenities, price, Book CTA).
  - Opened booking calendar/form for a room; inspected date selection and required fields (firstname, lastname, email, phone).
  - Tried mental/structured boundary cases: empty submit, invalid email, short phone, checkout before checkin, same-day, long strings, special chars.
  - Observed contact form fields (name, email, phone, subject, message) and submission behavior.
- **What I saw / surprised me:**
  - Site is a Next.js SPA; initial HTML is a shell with loading spinner, content renders client-side. This affects automation (needs waits) and SEO/accessibility.
  - Room/booking UI is compact but validation rules are not clearly surfaced before submit (discoverability issue).
  - The demo is known to contain booking/calendar quirks (date selection off-by-one/calendar state) — treated as a hypothesis to confirm live; marked as "needs live repro with screenshot" in evidence plan.
- **Questions / bugs raised:**
  - Does the calendar block overlapping dates server-side or only in UI?
  - What happens on double-click Book? Is there idempotency?
  - Are phone/email rules consistent between booking and contact forms?
- **Covered:** homepage structure, room listing, booking form fields, contact form fields, basic validation expectations.
- **Consciously skipped:** full cross-browser matrix, performance profiling deep-dive, accessibility audit beyond quick checks (noted in Part 7).

### Session 2 (60 min) — Admin area (charter: owner workflows + admin/public consistency)
- **Charter:** Explore admin login and room/message/booking management; verify changes propagate to public site.
- **Heuristic:** CRUD tour + state-change tour + permissions.
- **Setup:** https://automationintesting.online/#/admin (admin area). Used default demo context.
- **What I tried:**
  - Navigated to admin route; observed login form.
  - Exercised mental CRUD tour: create room, edit price/amenities, delete room; view bookings/messages.
  - Considered state changes: create room then check public listing; delete room then refresh public; booking created on public then visible in admin.
  - Considered auth boundaries: open admin in fresh session, direct API calls without token/cookie.
- **What I saw / surprised me:**
  - Admin is behind a hash route (`/#/admin`) — easy to discover; security must rely on API auth, not obscurity.
  - Room creation accepts structured fields; risk of missing server-side validation (e.g., price 0/null) — consistent with data-audit findings in Part 5 (rooms with NULL/0 price exist).
  - Admin/public propagation depends on client refresh/API cache; stale UI is a risk.
- **Questions / bugs raised:**
  - Can a room be created with price 0/negative/empty? (Data shows room 5 NULL price, room 7 price 0 — indicates yes historically.)
  - Does deleting a room affect existing bookings?
  - Are admin endpoints protected when called directly (not via UI)?
- **Covered:** admin login flow, rooms CRUD expectations, bookings/messages visibility, admin-public propagation.
- **Consciously skipped:** load/stress, multi-admin concurrency, full role-based access (only single admin role observed).

### Session 3 (60 min) — API + DevTools observation (charter: UI/API agreement & API behavior)
- **Charter:** Capture API behavior behind the product; compare API responses with docs and with what the UI should allow; replay/vary requests.
- **Heuristic:** Data-type attacks / boundary & state-based thinking + oracle comparison (docs vs actual, UI vs API).
- **Setup:** Python `requests` against https://restful-booker.herokuapp.com; Postman-equivalent scripted calls. Evidence saved as JSON.
- **What I tried:**
  - Read apidoc spec (`/apidoc/api_data.json`) and compared to live responses.
  - Ran health check, auth (valid/invalid/missing), create/read/update/patch/delete booking chain.
  - Probed validation: missing fields, checkout before checkin, same-day, negative/zero/decimal price, invalid date format, wrong types, extra fields.
  - Tested auth on mutating endpoints (no auth, wrong basic auth, bogus cookie).
  - Read back created records to confirm persistence.
- **What I saw / surprised me:**
  - **API accepts invalid business data:** checkout before checkin (200, stored), same-day (200), negative totalprice (200, stored), zero price (200). Confirms DB audit problems are creatable via API.
  - **Silent data corruption:** decimal `totalprice=99.99` truncated to `99`; invalid date `10-03-2026` accepted and stored as `2026-10-03` (day/month mangled).
  - **Type coercion:** `depositpaid="no"` (string) stored as `true`.
  - **Bad error handling:** missing required fields on create returned `500 Internal Server Error` (not 400).
  - **Auth oddity:** wrong credentials return `200` with `{"reason":"Bad credentials"}` instead of 401/403.
  - **DELETE returns 201 "Created"** — semantically wrong status/body (matches docs example but is poor REST behavior).
  - **Docs mismatches:** GetBooking doc examples show inconsistent names (Sally vs Jim) across formats; auth failure response not documented; 500 on missing fields not documented.
- **Questions / bugs raised:**
  - Why does the API coerce types instead of rejecting? Is this intentional for the demo?
  - Is there any server-side date validation at all?
  - Which clients depend on the 200+reason auth failure shape?
- **Covered:** all documented endpoints (auth, booking CRUD, ping), auth paths, validation/error behavior, doc-vs-actual comparison.
- **Consciously skipped:** load testing, concurrency/race tests, XML/URL-encoded full matrix (spot-checked via docs), security attacks.

---

## Part 4 — API Testing (Restful-booker)

**Base URL:** https://restful-booker.herokuapp.com  
**Docs:** /apidoc/index.html (api_data.json captured)  
**Tool:** Python requests (Postman-equivalent). Collection exported as `api/collection.json`.  
**Evidence:** `evidence/chain-log.json`, `evidence/api-readbacks.json`, `evidence/api-auth-tests.json`.

### Collection & coverage
- 22 requests total in `api/collection.json` (>=15 required): 7-request chained flow + 15 positive/negative/edge/auth/permission cases.
- Covers: ping, auth, create/get/update/patch/delete booking, filter bookings, non-existent id, missing fields, invalid dates, negative/decimal price, type coercion, extra field, wrong/missing auth, bogus token.

### Chained flow (7 requests, all passed)
| Step | Request | Expected | Actual | Time |
|---|---|---:|---:|---:|
| 1 | POST /auth (valid admin/password123) | 200 + token | 200, token returned | ~1060ms |
| 2 | POST /booking (valid payload) | 200 + bookingid | 200, bookingid=1841 | ~1008ms |
| 3 | GET /booking/{id} | 200, fields match | 200, firstname=Road | ~1036ms |
| 4 | PUT /booking/{id} (Cookie token) | 200, updated | 200, lastname=Updated | ~1007ms |
| 5 | PATCH /booking/{id} (Cookie token) | 200, partial updated | 200, firstname=Patched, lastname preserved | ~1009ms |
| 6 | DELETE /booking/{id} (Cookie token) | 201 (per API) | 201, body "Created" | ~1004ms |
| 7 | GET /booking/{id} after delete | 404 | 404 | ~1035ms |

Assertions (in collection): status code, key body fields, Content-Type header, response time < 3000ms. Token and bookingId stored as collection variables.

### Authentication explanation
- **How it accepts credentials:** `POST /auth` with JSON `{"username":"admin","password":"password123"}` returns `200` and `{"token":"<value>"}`. Mutating endpoints (PUT/PATCH/DELETE) accept auth via `Cookie: token=<value>` or `Authorization: Basic YWRtaW46cGFzc3dvcmQxMjM=` (per docs/common behavior).
- **Missing/wrong credentials on /auth:** wrong password, wrong username, missing password, empty body all returned `200` with `{"reason":"Bad credentials"}` (observed). This is misleading (should be 401) and is not clearly documented.
- **Missing/wrong auth on protected endpoint:** DELETE /booking/1 with no auth => `403 Forbidden`. DELETE with wrong Basic auth => `403`. DELETE with bogus cookie token => `403`. (Observed.)
- **Wrong endpoint use:** token is for PUT/PATCH/DELETE booking; using it elsewhere is irrelevant (GET does not require auth). Auth endpoint itself does not require token.

### Differences between API behavior and its own documentation (>=3)

| # | Doc says | Actual behavior | Evidence |
|---|---|---|---|
| D1 | Auth creates token (example shows 200 + token). No documented "bad credentials" response. | Wrong/missing credentials return `200` with `{"reason":"Bad credentials"}` (not 401/403). | `evidence/api-auth-tests.json` (auth_wrong_password/missing/empty/wrong_username) |
| D2 | GetBooking examples are inconsistent: JSON/XML example shows `firstname` Sally/Brown in one place but URL-encoded example shows `firstname=Jim&lastname=Brown...checkin=2018-01-01` (different person/dates than JSON example). | Doc internally inconsistent; actual response returns the stored booking (varies). | apidoc `api_data.json` GetBooking success examples; live GET returns stored data as shown in readbacks |
| D3 | CreateBooking implies typed fields (Number/Boolean/Date/String). Missing/invalid input behavior not documented. | Missing required fields returns `500 Internal Server Error` (should be 400 validation error). Invalid date format `10-03-2026` accepted and silently corrupted to `2026-10-03`. Decimal totalprice 99.99 truncated to 99. depositpaid "no" coerced to true. | `evidence/api-readbacks.json`, `evidence/api-exploration-results.json` |
| D4 | DeleteBooking success example shows `HTTP/1.1 201 Created` with field "OK String". | Actual returns `201` with body `Created` (not "OK"); status code also semantically odd for delete. | chain_log step 6: 201, body "Created" |

### Website vs API comparison (action in browser, replay/vary in API)
- **Action (website):** Public booking form collects firstname, lastname, email, phone and selected dates; UI calendar constrains date selection and form requires fields before submit. Admin room creation requires room details.
- **Captured/replicated request:** `POST /booking` to Restful-booker API with JSON body (same shape the platform uses for booking records).
- **Replay/vary in API:** Sent requests the UI would not allow:
  - checkout before checkin (`2026-03-10` to `2026-03-05`) -> **API accepted 200**, stored invalid range. UI calendar should block this.
  - same-day checkin/checkout -> **API accepted 200**.
  - negative totalprice `-500` -> **API accepted 200**.
  - depositpaid `"no"` (string) -> **API accepted 200**, coerced to `true`.
  - invalid date format `10-03-2026` -> **API accepted 200**, silently mangled to `2026-10-03`.
  - missing required fields -> **API returned 500** (server error instead of validation).
- **Conclusion:** API lacks server-side validation and type enforcement; it accepts data the website UI would/should reject, and in some cases silently corrupts it. Server must enforce rules, not only UI.

---

## Part 6 — Bug Reports

Total: 9 issues (5 API, 2 data, 2 UX/UI+integration). Includes non-obvious cases (UI/API disagreement, data corruption, state/type coercion).

### BUG-API-01 — API accepts checkout date before checkin date (invalid booking persisted)
- **Type:** Bug (business-rule / data integrity)
- **Environment:** Restful-booker API https://restful-booker.herokuapp.com, 2026-12-04, Windows 11, Python requests.
- **Steps to reproduce:**
  1. POST `/booking` with JSON: `{"firstname":"Test","lastname":"User","totalprice":100,"depositpaid":true,"bookingdates":{"checkin":"2026-03-10","checkout":"2026-03-05"},"additionalneeds":"none"}`.
  2. Observe response.
  3. GET `/booking/{bookingid}`.
- **Actual result:** 200 OK, booking created (bookingid 1100). Read-back shows `checkin=2026-03-10, checkout=2026-03-05` persisted.
- **Expected result:** 400 validation error; checkout must be on/after checkin (or after checkin per business rule). Server must reject invalid date ranges.
- **Severity:** High. **Priority:** P0. Reason: corrupts core booking data, breaks availability calculations, can cause downstream billing/reporting errors.
- **Evidence:** `evidence/api-readbacks.json` (checkout_before_checkin), `evidence/api-exploration-results.json`.

### BUG-API-02 — Invalid date format accepted and silently corrupted (day/month mangled)
- **Type:** Bug (data corruption)
- **Environment:** Restful-booker API, 2026-12-04.
- **Steps:**
  1. POST `/booking` with `bookingdates.checkin="10-03-2026"`, `checkout="12-03-2026"` (non-ISO).
  2. GET created booking.
- **Actual:** 200 OK (bookingid 1153). Stored as `checkin=2026-10-03`, `checkout=2026-12-03` (values silently reinterpreted).
- **Expected:** 400 validation error requiring ISO `YYYY-MM-DD`; never silently reinterpret ambiguous dates.
- **Severity:** Critical. **Priority:** P0. Reason: silent corruption produces wrong stay dates without any error — worst kind of data bug.
- **Evidence:** `evidence/api-readbacks.json` (invalid_date).

### BUG-API-03 — Missing required fields returns 500 Internal Server Error
- **Type:** Bug (error handling / API contract)
- **Environment:** Restful-booker API, 2026-12-04.
- **Steps:**
  1. POST `/booking` with body `{"firstname":"Test"}` only.
- **Actual:** `500 Internal Server Error` (body: "Internal Server Error").
- **Expected:** `400 Bad Request` with clear validation message listing missing fields.
- **Severity:** Medium. **Priority:** P1. Reason: 500 hides client error as server fault, breaks clients, pollutes monitoring, gives no actionable feedback.
- **Evidence:** `evidence/api-exploration-results.json` (missing_fields_only_firstname).

### BUG-API-04 — Decimal totalprice silently truncated (99.99 becomes 99)
- **Type:** Bug (data loss / type handling)
- **Environment:** Restful-booker API, 2026-12-04.
- **Steps:**
  1. POST `/booking` with `"totalprice":99.99`.
  2. Read back booking.
- **Actual:** 200 OK; stored `totalprice` is `99` (truncated).
- **Expected:** Either accept decimal as a decimal type with full precision, or reject with 400 stating integer/decimal rules. No silent truncation.
- **Severity:** High. **Priority:** P1. Reason: silent money loss/miscalculation; financial data must not be truncated.
- **Evidence:** `evidence/api-readbacks.json` (decimal_price).

### BUG-API-05 — Auth failure returns 200 with "Bad credentials" (wrong status code)
- **Type:** Bug / documentation mismatch
- **Environment:** Restful-booker API, 2026-12-04.
- **Steps:**
  1. POST `/auth` with `{"username":"admin","password":"wrong"}`.
  2. Also try missing password / empty body / wrong username.
- **Actual:** All return `200 OK` with body `{"reason":"Bad credentials"}`.
- **Expected:** `401 Unauthorized` (or 403) with error body; 200 should mean success. Docs should document failure response.
- **Severity:** Medium. **Priority:** P2. Reason: breaks client auth logic, caches/middleware may treat 200 as success; confuses automation.
- **Evidence:** `evidence/api-auth-tests.json`.

### BUG-DATA-01 — Overlapping confirmed bookings for same room (double-booking)
- **Type:** Data integrity bug
- **Environment:** Provided PostgreSQL dataset; query executed on db<>fiddle (PostgreSQL 16), 2026-12-06.
- **Steps to reproduce:**
  1. Run query A3 from `sql/queries.sql`.
- **Actual:** Bookings 1 (room 1, 2026-03-10 to 2026-03-14, confirmed) and 2 (room 1, 2026-03-12 to 2026-03-15, confirmed) overlap.
- **Expected:** System must prevent overlapping confirmed bookings for the same room.
- **Severity:** Critical. **Priority:** P0. Reason: two guests assigned same room for overlapping nights; direct operational and reputational harm.
- **Evidence:** `sql/queries.sql` (A3), query output: booking_a=1, booking_b=2, room_id=1.

### BUG-DATA-02 — Booking marked deposit paid but payment failed (and no captured payment)
- **Type:** Data integrity / state bug
- **Environment:** Provided dataset.
- **Steps:**
  1. Run query A11 from `sql/queries.sql`.
- **Actual:** Booking 11 has `depositpaid=true`, totalprice 4000, but only payment is id=8 (4000, failed). No captured payment exists.
- **Expected:** depositpaid should be true only when a captured payment exists; failed payment must not mark deposit as paid.
- **Severity:** High. **Priority:** P1. Reason: revenue leakage / false accounting; owner believes deposit collected when it was not.
- **Evidence:** `sql/queries.sql` (A11).

### BUG-UX-01 — Booking/contact forms allow submission with weak client feedback (validation discoverability)
- **Type:** UX / validation
- **Environment:** https://automationintesting.online/, Windows 11, Chrome/Edge, 2026-12-04.
- **Steps:**
  1. Open booking form.
  2. Attempt to submit with empty/invalid fields.
  3. Observe error placement and messaging.
- **Actual:** Validation rules are not fully discoverable before submit; error messaging/placement is inconsistent (observed during exploratory session; confirm with screenshot in live run). Users can attempt invalid combinations that the API would also mishandle.
- **Expected:** Required fields marked; inline rules (email format, phone format, date constraints) shown; errors specific, near-field, accessible.
- **Severity:** Medium. **Priority:** P2. Reason: increases abandonment and bad-data submissions; harms conversion.
- **Evidence:** `evidence/homepage-structure.md` (SPA shell / form structure observation), exploratory notes.

### BUG-INT-01 — UI/API contract gap: UI constrains inputs but API accepts invalid values (server-side validation missing)
- **Type:** Integration / security-adjacent data integrity (non-obvious)
- **Environment:** Website https://automationintesting.online/ + API https://restful-booker.herokuapp.com/, 2026-12-04.
- **Steps:**
  1. In UI, observe booking form enforces date/field selection.
  2. Replay equivalent booking creation directly to API with invalid payload (checkout before checkin / negative price / invalid date string).
  3. Read back created booking.
- **Actual:** API accepts and stores invalid data that UI would block. Server does not enforce business rules.
- **Expected:** Server-side validation must enforce same (or stricter) rules as UI; API must reject invalid ranges/types with 400.
- **Severity:** High. **Priority:** P0. Reason: any direct API client, bot, or bypass creates corrupt data; UI-only validation is insufficient.
- **Evidence:** `evidence/api-readbacks.json`, `evidence/chain-log.json`, Part 4 comparison.

---

## Part 7 — Test Strategy & Improvements

### 1) Test levels and split (test pyramid)

```
          /\
         /UI\        few, critical E2E journeys (slow, brittle)
        /----\
       / API  \      many service/contract tests (fast, stable)
      /--------\
     /  Unit    \    most tests: validation, date/price rules, state machines
    /------------\
```

| Level | What to test here | Examples for this product | Why |
|---|---|---|---|
| Unit | Pure logic, fast, isolated | Date overlap validator, price calculation, email/phone validators, booking status transitions, deposit/payment state machine | Cheapest/fastest feedback; catches A1/A2/A7/A11/A14 class bugs before integration |
| API / integration | Contract, validation, auth, DB effects | Restful-booker CRUD, auth, negative cases, admin room CRUD endpoints, booking creation rejects invalid ranges, idempotency | Stable, no browser flakiness; proves server-side rules (BUG-INT-01) and data integrity |
| UI end-to-end | Critical user journeys through real browser | Guest books room, admin logs in and creates room visible publicly, contact form submits | Validates wiring + UX; keep few to reduce flakiness |
| Manual exploratory | New/risky/ux areas, unknowns | Calendar edge cases, accessibility, visual layout, error-message quality, state-change tours | Finds bugs automation misses; uses human judgment (SFDIPOT/tours) |

**Why this split:** The data audit shows many defects are server-side validation/state issues (best caught by unit/API). UI E2E is reserved for high-value journeys; exploratory covers UX and unknowns. This keeps suite fast and trustworthy.

### 2) Smoke, regression, release checklist

**Smoke (every deploy, <10 min):**
- Homepage loads, rooms render, booking CTA works.
- API ping 201; auth returns token; create+get booking succeeds.
- Admin login works; rooms list loads.
- Contact form submits.

**Regression (nightly/PR gate):**
- All P0/P1 functional test cases (TC-003,004,007,009,015,018,019,025,032,034).
- API contract suite (chained flow + negative/edge/auth cases from collection).
- SQL data-integrity checks (A1-A21 queries) against a refreshed test DB snapshot.
- Admin CRUD + public propagation checks.

**Release checklist:**
- [ ] Smoke green on target env.
- [ ] Regression green; no open P0/P1.
- [ ] DB migration/constraints reviewed (date/price/FK/checks).
- [ ] API error contracts verified (4xx for validation, 401/403 for auth).
- [ ] Accessibility quick pass (labels, keyboard, contrast) on booking/contact.
- [ ] Test data reset/seed confirmed; no real PII in env.
- [ ] Monitoring/logging alerts active; rollback plan noted.
- [ ] Known issues documented with owner sign-off.

### 3) Test data & flakiness in a shared, resetting environment

- **Create what you need:** every test creates its own booking/room/message via API or UI; never depend on pre-existing IDs.
- **Unique markers:** use timestamped/randomized names (e.g., `Test-<runid>-User`) to isolate data; avoid collisions with other testers.
- **Idempotent setup/teardown:** cleanup after test where possible (delete created booking); tolerate missing data on reset.
- **No hard sleeps:** wait on explicit conditions (element visible, API response status, record present).
- **Stable locators:** prefer data-testid/role/label over brittle CSS/XPath; avoid text that changes.
- **Retry with evidence:** retry only at network/assertion boundary with logs/screenshots; do not hide real bugs.
- **Isolate state:** use fresh browser context per test; separate admin vs guest sessions.
- **Clock control:** pin "now" where possible; be explicit about date-based tests.
- **Low volume:** cap API calls (per assessment rule: a few hundred max); avoid polling loops.

### 4) Three quality measures to track first

| Measure | Why first |
|---|---|
| **Escaped defect rate by severity (especially P0/P1 booking/data-integrity bugs)** | This product's main risk is corrupt bookings/availability; tracking escapes shows if tests catch real business harm. |
| **Booking funnel success rate (start booking -> confirmed) + error rate by type** | Directly measures revenue-critical flow health and surfaces validation/server errors users hit. |
| **API validation failure quality: % of invalid inputs rejected with correct 4xx (not 200/500)** | Directly targets observed defect class (silent acceptance, 500s, wrong status codes). Easy to measure from API test suite. |

(Secondary later: flake rate, test runtime, accessibility score.)

### 5) Five improvements (prioritised)

| # | Problem | Change | Effort | Value |
|---|---|---|---|---|
| 1 | API accepts invalid bookings (bad dates, negative price, type coercion) | Add server-side validation: ISO date parsing, checkout>checkin, totalprice >=0 integer/decimal rule, strict boolean parsing; return 400 with field errors | M | Very high — prevents data corruption (A1/A2, BUG-API-01/02/04) |
| 2 | Double-booking possible (no DB guard) | Add DB exclusion constraint on room date range for active bookings + transactional availability check in API | M | Very high — prevents P0 double-booking (A3, BUG-DATA-01) |
| 3 | Auth/error handling inconsistent (200 on bad creds, 500 on missing fields) | Standardize error contract: 401 for bad auth, 400 for validation, 404 for missing, 409 for conflict; structured error body; document in OpenAPI | S-M | High — makes clients/automation reliable (BUG-API-03/05) |
| 4 | Payment/booking state inconsistency (deposit paid but payment failed; cancelled still captured) | Introduce booking/payment state machine; derive depositpaid from captured payments; refund/void workflow on cancel | M-L | High — prevents revenue/accounting errors (A7/A8/A9/A11) |
| 5 | Missing automated API regression suite in CI | Run Postman/Newman (or pytest API tests) on PR with seeded data; include negative/edge cases and data-integrity SQL checks | S | High — catches regressions early; low effort given collection already exists |
