-- ============================================================
-- Algohire QA Take-Home Assessment - Part 5: SQL Data Verification
-- Database: PostgreSQL (run on dbfiddle.uk or db-fiddle.com, PostgreSQL)
-- "Now" = 2026-03-01 00:00
-- ============================================================

-- Schema + data (as provided)
CREATE TABLE rooms (id INT PRIMARY KEY, room_number TEXT, room_type TEXT, beds INT, price_per_night INT, accessible BOOLEAN);
CREATE TABLE guests (id INT PRIMARY KEY, firstname TEXT, lastname TEXT, email TEXT, phone TEXT, created_at DATE);
CREATE TABLE bookings (id INT PRIMARY KEY, room_id INT, guest_id INT, checkin DATE, checkout DATE, totalprice INT, depositpaid BOOLEAN, status TEXT, created_at TIMESTAMP);
CREATE TABLE payments (id INT PRIMARY KEY, booking_id INT, amount INT, kind TEXT, status TEXT, paid_at TIMESTAMP);
CREATE TABLE messages (id INT PRIMARY KEY, guest_id INT, subject TEXT, created_at TIMESTAMP, is_read BOOLEAN);

INSERT INTO rooms VALUES
(1,'101','Single',1,2500,FALSE),
(2,'102','Double',2,4000,TRUE),
(3,'103','Twin',2,3800,FALSE),
(4,'201','Family',4,6500,TRUE),
(5,'202','Suite',2,NULL,FALSE),
(6,'101','Double',2,4000,FALSE),
(7,'203','Single',1,0,FALSE);

INSERT INTO guests VALUES
(1,'Rahul','Verma','rahul.verma@example.com','9800000001','2026-01-04'),
(2,'Meera','Nair','meera.nair@example.com','9800000002','2026-01-09'),
(3,'Arjun','Mehta','arjun.mehta@example.com',NULL,'2026-01-15'),
(4,'Rahul','Verma','Rahul.Verma@example.com','9800000001','2026-01-20'),
(5,'Fatima','Khan','fatima.khanexample.com','9800000005','2026-02-01'),
(6,'Daniel','Joseph','daniel.joseph@example.com','9800000006','2026-02-11'),
(7,'Priya','Iyer','priya.iyer@example.com','9800000007','2026-02-14'),
(8,'Sameer','Ali','sameer.ali@example.com','9800000008','2026-02-25');

INSERT INTO bookings VALUES
(1,1,1,'2026-03-10','2026-03-14',10000,TRUE,'confirmed','2026-02-01 10:00'),
(2,1,2,'2026-03-12','2026-03-15',7500,TRUE,'confirmed','2026-02-03 11:30'),
(3,2,3,'2026-03-05','2026-03-03',8000,FALSE,'confirmed','2026-02-04 09:15'),
(4,3,4,'2026-03-20','2026-03-20',3800,FALSE,'confirmed','2026-02-06 16:00'),
(5,4,6,'2026-02-10','2026-02-13',19500,TRUE,'confirmed','2026-02-20 12:00'),
(6,9,7,'2026-03-08','2026-03-09',2500,TRUE,'confirmed','2026-02-15 08:45'),
(7,2,42,'2026-03-18','2026-03-21',12000,TRUE,'confirmed','2026-02-16 14:20'),
(8,4,2,'2026-03-25','2026-03-28',21000,TRUE,'Confirmed','2026-02-18 19:05'),
(9,3,8,'2026-03-12','2026-03-14',7600,TRUE,'cancelled','2026-02-22 07:40'),
(10,2,1,'2026-04-02','2026-04-04',8000,FALSE,'confirmed','2026-02-26 21:10'),
(11,6,6,'2026-03-12','2026-03-13',4000,TRUE,'confirmed','2026-02-27 10:00');

INSERT INTO payments VALUES
(1,1,10000,'charge','captured','2026-02-01 10:02'),
(2,2,7500,'charge','captured','2026-02-03 11:31'),
(3,2,7500,'charge','captured','2026-02-03 11:31'),
(4,5,19500,'charge','captured','2026-02-20 12:01'),
(5,8,25000,'charge','captured','2026-02-18 19:06'),
(6,9,7600,'charge','captured','2026-02-22 07:41'),
(7,15,4000,'charge','captured','2026-02-24 13:00'),
(8,11,4000,'charge','failed','2026-02-27 10:01'),
(9,6,2500,'charge','captured','2026-02-15 08:40');

INSERT INTO messages VALUES
(1,2,'Late check-in','2026-02-03 12:00',TRUE),
(2,1,'Parking','2026-02-02 09:00',FALSE),
(3,99,'Refund request','2026-02-23 18:30',FALSE),
(4,8,'Cancellation','2026-02-22 07:45',TRUE);

-- ============================================================
-- 1) REQUIRED QUERIES
-- ============================================================

-- Q1: Every room with its number of confirmed bookings and total booked value, showing 0 for rooms with none.
-- Explanation: LEFT JOIN keeps rooms with no bookings; FILTER counts/sums only confirmed rows (case-insensitive to catch 'Confirmed'); COALESCE turns NULL sum into 0.
SELECT r.id,
       r.room_number,
       r.room_type,
       COUNT(b.id) FILTER (WHERE LOWER(b.status) = 'confirmed') AS confirmed_booking_count,
       COALESCE(SUM(b.totalprice) FILTER (WHERE LOWER(b.status) = 'confirmed'), 0) AS total_booked_value
FROM rooms r
LEFT JOIN bookings b ON b.room_id = r.id
GROUP BY r.id, r.room_number, r.room_type
ORDER BY r.id;
-- Expected output (verified):
--  id | room_number | room_type | confirmed_booking_count | total_booked_value
--   1 | 101         | Single    |                       2 |              17500
--   2 | 102         | Double    |                       3 |              28000
--   3 | 103         | Twin      |                       1 |               3800
--   4 | 201         | Family    |                       2 |              40500
--   5 | 202         | Suite     |                       0 |                  0
--   6 | 101         | Double    |                       1 |               4000
--   7 | 203         | Single    |                       0 |                  0

-- Q2: Guests with more than one booking.
-- Explanation: GROUP BY guest identity and HAVING COUNT>1 returns only guests who appear on multiple booking rows.
SELECT g.id,
       g.firstname,
       g.lastname,
       g.email,
       COUNT(b.id) AS booking_count
FROM guests g
JOIN bookings b ON b.guest_id = g.id
GROUP BY g.id, g.firstname, g.lastname, g.email
HAVING COUNT(b.id) > 1
ORDER BY booking_count DESC, g.id;
-- Expected output (verified):
--  id | firstname | lastname | email                   | booking_count
--   1 | Rahul     | Verma    | rahul.verma@example.com |             2
--   2 | Meera     | Nair     | meera.nair@example.com  |             2
--   6 | Daniel    | Joseph   | daniel.joseph@example.com |           2

-- Q3: Rooms free for every night from 2026-03-12 to the morning of 2026-03-14 (checkout day frees the room).
-- Explanation: requested window is [2026-03-12, 2026-03-14) (2 nights). A confirmed booking blocks if it overlaps: checkin < req_end AND checkout > req_start; checkout == req_start means freed that day so no overlap.
SELECT r.id, r.room_number, r.room_type
FROM rooms r
WHERE NOT EXISTS (
    SELECT 1
    FROM bookings b
    WHERE b.room_id = r.id
      AND LOWER(b.status) = 'confirmed'
      AND b.checkin < DATE '2026-03-14'
      AND b.checkout > DATE '2026-03-12'
)
ORDER BY r.id;
-- Expected output (verified): rooms 2,3,4,5,7 are free.
-- Room 1 blocked by booking 1 (10-14) and booking 2 (12-15). Room 6 blocked by booking 11 (12-13). Room 3's booking 9 is cancelled so it does not block.
--  id | room_number | room_type
--   2 | 102         | Double
--   3 | 103         | Twin
--   4 | 201         | Family
--   5 | 202         | Suite
--   7 | 203         | Single

-- Q4: Nights booked per room in March 2026.
-- Explanation: for each confirmed booking compute overlap days between [checkin,checkout) and [2026-03-01,2026-04-01), clamp negatives to 0, sum per room; LEFT JOIN + COALESCE shows 0 for rooms with no March nights.
SELECT r.id,
       r.room_number,
       r.room_type,
       COALESCE(SUM(
           GREATEST(
               (LEAST(b.checkout, DATE '2026-04-01') - GREATEST(b.checkin, DATE '2026-03-01')),
               0
           )
       ) FILTER (WHERE LOWER(b.status) = 'confirmed'), 0) AS nights_booked_in_march
FROM rooms r
LEFT JOIN bookings b ON b.room_id = r.id
GROUP BY r.id, r.room_number, r.room_type
ORDER BY r.id;
-- Expected output (verified):
--  id | room_number | room_type | nights_booked_in_march
--   1 | 101         | Single    |                      7  (booking 1: 4 nights + booking 2: 3 nights; overlap is double-counted, flagged in audit)
--   2 | 102         | Double    |                      3  (booking 7 only; booking 3 has negative span -> 0; booking 10 is in April)
--   3 | 103         | Twin      |                      0  (booking 4 is same-day 0 nights; booking 9 cancelled)
--   4 | 201         | Family    |                      3  (booking 8: 25-28)
--   5 | 202         | Suite     |                      0
--   6 | 101         | Double    |                      1  (booking 11: 12-13)
--   7 | 203         | Single    |                      0

-- ============================================================
-- 2) DATA AUDIT - every data problem found
-- Each: query, output, likely application bug, DB constraint/check to prevent it.
-- ============================================================

-- A1. Checkout before checkin (invalid stay).
-- Query:
SELECT id, room_id, guest_id, checkin, checkout, status
FROM bookings
WHERE checkout < checkin;
-- Output:
--  id | room_id | guest_id |  checkin   |  checkout  |  status
--   3 |       2 |        3 | 2026-03-05 | 2026-03-03 | confirmed
-- Likely app bug: booking form/API accepted dates without validating checkout >= checkin (or no server-side date-range rule).
-- Prevention: CHECK (checkout >= checkin) on bookings; reject at API with 400.

-- A2. Zero-night booking (checkin == checkout).
-- Query:
SELECT id, room_id, guest_id, checkin, checkout, status
FROM bookings
WHERE checkout = checkin;
-- Output:
--  id | room_id | guest_id |  checkin   |  checkout  |  status
--   4 |       3 |        4 | 2026-03-20 | 2026-03-20 | confirmed
-- Likely app bug: no minimum-stay validation; same-day treated as valid.
-- Prevention: CHECK (checkout > checkin) (or >= checkin+1 day) on bookings.

-- A3. Overlapping confirmed bookings for the same room (double-booking).
-- Query:
SELECT a.id AS booking_a, b.id AS booking_b, a.room_id, a.checkin AS a_in, a.checkout AS a_out, b.checkin AS b_in, b.checkout AS b_out
FROM bookings a
JOIN bookings b ON a.room_id = b.room_id AND a.id < b.id
WHERE LOWER(a.status) = 'confirmed' AND LOWER(b.status) = 'confirmed'
  AND a.checkin < b.checkout AND b.checkin < a.checkout;
-- Output:
--  booking_a | booking_b | room_id |    a_in    |   a_out    |    b_in    |   b_out
--          1 |         2 |       1 | 2026-03-10 | 2026-03-14 | 2026-03-12 | 2026-03-15
-- Likely app bug: availability check not atomic / not enforced on server; two bookings accepted for same room & overlapping nights.
-- Prevention: exclusion constraint on room_id for daterange(checkin,checkout) WHERE status confirmed (PostgreSQL: EXCLUDE USING gist (room_id WITH =, daterange(checkin,checkout) WITH &&)); plus transactional availability check.

-- A4. Booking references a non-existent room (orphan room_id).
-- Query:
SELECT b.id, b.room_id, b.guest_id, b.status
FROM bookings b
LEFT JOIN rooms r ON r.id = b.room_id
WHERE r.id IS NULL;
-- Output:
--  id | room_id | guest_id |  status
--   6 |       9 |        7 | confirmed
-- Likely app bug: room id accepted without FK validation (or room deleted after booking without cascade/guard).
-- Prevention: FOREIGN KEY (room_id) REFERENCES rooms(id) ON DELETE RESTRICT.

-- A5. Booking references a non-existent guest (orphan guest_id).
-- Query:
SELECT b.id, b.room_id, b.guest_id, b.status
FROM bookings b
LEFT JOIN guests g ON g.id = b.guest_id
WHERE g.id IS NULL;
-- Output:
--  id | room_id | guest_id |  status
--   7 |       2 |       42 | confirmed
-- Likely app bug: guest record missing / deleted / never created; booking creation did not enforce guest FK.
-- Prevention: FOREIGN KEY (guest_id) REFERENCES guests(id) ON DELETE RESTRICT.

-- A6. Inconsistent status casing ('Confirmed' vs 'confirmed').
-- Query:
SELECT id, status FROM bookings WHERE status <> LOWER(status);
-- Output:
--  id |  status
--   8 | Confirmed
-- Likely app bug: status stored from free-text/UI input without normalization; mixed casing across code paths.
-- Prevention: CHECK (status IN ('confirmed','cancelled','pending')) or an ENUM type; normalize to lowercase in application.

-- A7. Cancelled booking still has a captured charge and is counted as deposit paid.
-- Query:
SELECT b.id, b.status, b.depositpaid, b.totalprice, p.id AS payment_id, p.amount, p.status AS payment_status
FROM bookings b
JOIN payments p ON p.booking_id = b.id
WHERE LOWER(b.status) = 'cancelled' AND p.status = 'captured';
-- Output:
--  id |  status   | depositpaid | totalprice | payment_id | amount | payment_status
--   9 | cancelled | t           |       7600 |          6 |   7600 | captured
-- Likely app bug: cancellation flow did not trigger refund/void and did not update depositpaid/payment state; no state machine linking booking status to payments.
-- Prevention: booking status state machine; trigger/job to create refund on cancellation; CHECK or business rule preventing cancelled+depositpaid unless refunded; reconciliation constraint.

-- A8. Payment amount does not match booking total (overcharged).
-- Query:
SELECT b.id AS booking_id, b.totalprice, p.id AS payment_id, p.amount, p.kind, p.status
FROM bookings b
JOIN payments p ON p.booking_id = b.id
WHERE p.kind = 'charge' AND p.status = 'captured' AND p.amount <> b.totalprice;
-- Output:
--  booking_id | totalprice | payment_id | amount |  kind  |  status
--          8 |      21000 |          5 |  25000 | charge | captured
-- Likely app bug: payment amount taken from client input or stale quote; no server-side verification against booking total.
-- Prevention: CHECK/trigger that captured charge amount equals booking totalprice (or <= total with separate balance table); compute amount server-side.

-- A9. Duplicate captured payment for the same booking.
-- Query:
SELECT booking_id, amount, kind, status, COUNT(*) AS cnt, ARRAY_AGG(id ORDER BY id) AS payment_ids
FROM payments
WHERE status = 'captured' AND kind = 'charge'
GROUP BY booking_id, amount, kind, status
HAVING COUNT(*) > 1;
-- Output:
--  booking_id | amount |  kind  |  status  | cnt | payment_ids
--          2 |   7500 | charge | captured |   2 | {2,3}
-- Likely app bug: double-submit / retry without idempotency key; payment endpoint not idempotent.
-- Prevention: unique idempotency key on payments; UNIQUE partial index on (booking_id, kind) WHERE status='captured' (if one captured charge allowed); client-side double-click guard (not sufficient alone).

-- A10. Payment references a non-existent booking (orphan payment).
-- Query:
SELECT p.id, p.booking_id, p.amount, p.status
FROM payments p
LEFT JOIN bookings b ON b.id = p.booking_id
WHERE b.id IS NULL;
-- Output:
--  id | booking_id | amount |  status
--   7 |         15 |   4000 | captured
-- Likely app bug: payment recorded against wrong/non-existent booking id; no FK enforcement.
-- Prevention: FOREIGN KEY (booking_id) REFERENCES bookings(id).

-- A11. Booking marked deposit paid but its payment failed (and no successful capture).
-- Query:
SELECT b.id, b.depositpaid, b.totalprice, p.id AS payment_id, p.amount, p.status AS payment_status
FROM bookings b
JOIN payments p ON p.booking_id = b.id
WHERE b.depositpaid = TRUE
GROUP BY b.id, b.depositpaid, b.totalprice, p.id, p.amount, p.status
HAVING p.status = 'failed'
   AND NOT EXISTS (SELECT 1 FROM payments p2 WHERE p2.booking_id = b.id AND p2.status = 'captured');
-- Output:
--  id | depositpaid | totalprice | payment_id | amount | payment_status
--  11 | t           |       4000 |          8 |   4000 | failed
-- Likely app bug: UI set depositpaid=true optimistically before payment confirmation; status not driven by payment gateway result.
-- Prevention: derive depositpaid from captured payments (or update only on confirmed gateway callback); CHECK consistency via trigger.

-- A12. Captured payment exists before the booking was created (impossible timeline).
-- Query:
SELECT b.id AS booking_id, b.created_at AS booking_created, p.id AS payment_id, p.paid_at AS payment_paid
FROM bookings b
JOIN payments p ON p.booking_id = b.id
WHERE p.status = 'captured' AND p.paid_at < b.created_at;
-- Output:
--  booking_id |   booking_created   | payment_id |     payment_paid
--          6 | 2026-02-15 08:45:00 |          9 | 2026-02-15 08:40:00
-- Likely app bug: clock skew, or payment recorded against wrong booking, or booking created_at overwritten.
-- Prevention: CHECK (paid_at >= booking.created_at) via trigger; server-generated timestamps only.

-- A13. Duplicate guest records (same person, same phone, email differs only by case).
-- Query:
SELECT LOWER(email) AS normalized_email, phone, COUNT(*) AS cnt, ARRAY_AGG(id ORDER BY id) AS guest_ids, ARRAY_AGG(email ORDER BY id) AS emails
FROM guests
GROUP BY LOWER(email), phone
HAVING COUNT(*) > 1;
-- Output:
--     normalized_email     |   phone    | cnt | guest_ids |                      emails
--  rahul.verma@example.com | 9800000001 |   2 | {1,4}     | {rahul.verma@example.com,Rahul.Verma@example.com}
-- Likely app bug: email uniqueness checked case-sensitively or not at all; no dedupe on phone; guest created again instead of reused.
-- Prevention: UNIQUE index on LOWER(email); UNIQUE on phone (where not null); normalize email on write.

-- A14. Invalid email format stored.
-- Query:
SELECT id, firstname, lastname, email
FROM guests
WHERE email IS NULL
   OR email !~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$';
-- Output:
--  id | firstname | lastname |           email
--   5 | Fatima    | Khan     | fatima.khanexample.com
-- Likely app bug: no server-side email format validation (missing '@' domain dot check).
-- Prevention: CHECK (email ~* '^[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}$'); validate at API/UI.

-- A15. Guest missing phone number.
-- Query:
SELECT id, firstname, lastname, email, phone FROM guests WHERE phone IS NULL OR BTRIM(phone) = '';
-- Output:
--  id | firstname | lastname |          email           | phone
--   3 | Arjun     | Mehta    | arjun.mehta@example.com  |
-- Likely app bug: phone not mandatory in form; no completeness check.
-- Prevention: NOT NULL + CHECK (BTRIM(phone) <> '') if phone is required by business rule; otherwise document as optional.

-- A16. Room with NULL price_per_night.
-- Query:
SELECT id, room_number, room_type, price_per_night FROM rooms WHERE price_per_night IS NULL;
-- Output:
--  id | room_number | room_type | price_per_night
--   5 | 202         | Suite     |
-- Likely app bug: room created without price; no required-field validation.
-- Prevention: NOT NULL on price_per_night; CHECK (price_per_night > 0).

-- A17. Room with zero price_per_night.
-- Query:
SELECT id, room_number, room_type, price_per_night FROM rooms WHERE price_per_night = 0;
-- Output:
--  id | room_number | room_type | price_per_night
--   7 | 203         | Single    |               0
-- Likely app bug: default 0 used when price missing; no minimum-price validation.
-- Prevention: CHECK (price_per_night > 0).

-- A18. Duplicate room number (room 101 appears twice).
-- Query:
SELECT room_number, COUNT(*) AS cnt, ARRAY_AGG(id ORDER BY id) AS room_ids, ARRAY_AGG(room_type ORDER BY id) AS types
FROM rooms
GROUP BY room_number
HAVING COUNT(*) > 1;
-- Output:
--  room_number | cnt | room_ids |      types
--  101         |   2 | {1,6}    | {Single,Double}
-- Likely app bug: no uniqueness check on room_number; admin created duplicate room entry.
-- Prevention: UNIQUE (room_number).

-- A19. Message references a non-existent guest (orphan message).
-- Query:
SELECT m.id, m.guest_id, m.subject
FROM messages m
LEFT JOIN guests g ON g.id = m.guest_id
WHERE g.id IS NULL;
-- Output:
--  id | guest_id |    subject
--   3 |       99 | Refund request
-- Likely app bug: message stored with bad guest id; guest deleted without handling messages.
-- Prevention: FOREIGN KEY (guest_id) REFERENCES guests(id).

-- A20. Confirmed booking in the past (relative to 2026-03-01 00:00 "now") with no completion state - data smells / lifecycle gap.
-- Query:
SELECT id, room_id, guest_id, checkin, checkout, status, created_at
FROM bookings
WHERE LOWER(status) = 'confirmed' AND checkout < TIMESTAMP '2026-03-01 00:00';
-- Output:
--  id | room_id | guest_id |  checkin   |  checkout  |  status   |     created_at
--   5 |       4 |        6 | 2026-02-10 | 2026-02-13 | confirmed | 2026-02-20 12:00:00
-- (Also note booking 5 was created_at 2026-02-20 which is AFTER the stay ended - impossible.)
-- Likely app bug: no lifecycle transition to completed/no-show; backdated/manual insert; created_at not server-set.
-- Prevention: status lifecycle (confirmed -> checked_in -> completed/cancelled/no_show); CHECK created_at <= checkin (or <= now()); server timestamps.

-- A21. Booking created after the stay ended (booking 5).
-- Query:
SELECT id, checkin, checkout, created_at
FROM bookings
WHERE created_at > checkout::timestamp + INTERVAL '1 day';
-- Output:
--  id |  checkin   |  checkout  |     created_at
--   5 | 2026-02-10 | 2026-02-13 | 2026-02-20 12:00:00
-- Likely app bug: manual DB edit or system clock issue; created_at not trustworthy.
-- Prevention: server-generated created_at DEFAULT now(); audit trail; disallow backdating.

-- ============================================================
-- 3) FROM DATA TO API - can Restful-booker API create the same problem?
-- Tested against https://restful-booker.herokuapp.com on 2026-12-04 (session date).
-- Tool: Python requests (equivalent to Postman/curl). Full evidence in evidence/api-data-problems.md and evidence/api_readbacks.json.
-- ============================================================

-- Problem picked #1: Checkout before checkin (A1) / zero-night stay (A2).
-- API request:
--   POST https://restful-booker.herokuapp.com/booking
--   Content-Type: application/json
--   {"firstname":"Test","lastname":"User","totalprice":100,"depositpaid":true,
--    "bookingdates":{"checkin":"2026-03-10","checkout":"2026-03-05"},"additionalneeds":"none"}
-- API response:
--   HTTP/1.1 200 OK
--   {"bookingid":1100,"booking":{"firstname":"Test","lastname":"User","totalprice":100,"depositpaid":true,
--    "bookingdates":{"checkin":"2026-03-10","checkout":"2026-03-05"},"additionalneeds":"none"}}
-- Read-back (GET /booking/1100): confirmed stored as checkin 2026-03-10, checkout 2026-03-05.
-- VERDICT: YES. API allows checkout before checkin, same as DB booking 3.
-- Same-day (checkin==checkout) also accepted: POST returned 200 with bookingid 1105, stored as 2026-03-20/2026-03-20 (same as DB booking 4).

-- Problem picked #2: Invalid/malformed date value stored (related to A1/A2 data-integrity class).
-- API request:
--   POST https://restful-booker.herokuapp.com/booking
--   Content-Type: application/json
--   {"firstname":"Test","lastname":"User","totalprice":100,"depositpaid":true,
--    "bookingdates":{"checkin":"10-03-2026","checkout":"12-03-2026"},"additionalneeds":"none"}
-- API response:
--   HTTP/1.1 200 OK
--   {"bookingid":1153,"booking":{"firstname":"Test","lastname":"User","totalprice":100,"depositpaid":true,
--    "bookingdates":{"checkin":"2026-10-03","checkout":"2026-12-03"},"additionalneeds":"none"}}
-- Read-back (GET /booking/1153): stored as checkin 2026-10-03, checkout 2026-12-03 (day/month swapped silently).
-- VERDICT: YES. API accepts non-ISO date input and silently corrupts it (10-03-2026 became 2026-10-03). This creates wrong booking dates with no error.

-- (Bonus observed during same test run, relevant to data integrity)
-- Negative totalprice accepted: POST totalprice -500 => 200, stored as -500 (bookingid 1115).
-- Decimal totalprice silently truncated: POST totalprice 99.99 => 200, stored as 99 (bookingid 1134).
-- depositpaid "no" (string) coerced to true: POST depositpaid "no" => 200, stored as depositpaid true (bookingid 1575).
-- Missing required fields: POST {"firstname":"Test"} => 500 Internal Server Error (should be 400).

-- ============================================================
-- 4) BUG REPORT - most serious data problem (for a developer)
-- See report/report.md (Bug D-01) for the formatted report. Summary:
-- Title: Overlapping confirmed bookings allowed for same room (double-booking)
-- Severity: Critical | Priority: P0
-- Evidence: SQL query A3 returns booking 1 and 2 overlapping on room 1 (2026-03-10..14 vs 2026-03-12..15, both confirmed).
-- Impact: two guests sold same room for same nights; operational conflict, refund/reputation cost.
-- Root cause: no DB exclusion constraint + no atomic availability check in booking flow.
-- Fix: add EXCLUDE constraint on daterange + transactional availability check; add integration test.
-- ============================================================
