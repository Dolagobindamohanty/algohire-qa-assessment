# SQL evidence - db<>fiddle (PostgreSQL 16)

Executed on https://dbfiddle.uk/ (PostgreSQL 16) on 2026-12-06.
Schema + data from the assessment were loaded, then each query was run. Outputs below are copied from the db<>fiddle result grid.

Screenshots: `dbfiddle-q1-q4.png` (Q1-Q4) and `dbfiddle-a3-a11.png` (A3, A11).

## Q1 - Confirmed bookings and total booked value per room (0 for none)
```sql
SELECT r.id, r.room_number, r.room_type,
       COUNT(b.id) FILTER (WHERE LOWER(b.status) = 'confirmed') AS confirmed_booking_count,
       COALESCE(SUM(b.totalprice) FILTER (WHERE LOWER(b.status) = 'confirmed'), 0) AS total_booked_value
FROM rooms r
LEFT JOIN bookings b ON b.room_id = r.id
GROUP BY r.id, r.room_number, r.room_type
ORDER BY r.id;
```
Output:
```
id  room_number  room_type  confirmed_booking_count  total_booked_value
1   101          Single     2                        17500
2   102          Double     3                        28000
3   103          Twin       1                        3800
4   201          Family     2                        40500
5   202          Suite      0                        0
6   101          Double     1                        4000
7   203          Single     0                        0
```

## Q2 - Guests with more than one booking
```sql
SELECT g.id, g.firstname, g.lastname, g.email, COUNT(b.id) AS booking_count
FROM guests g
JOIN bookings b ON b.guest_id = g.id
GROUP BY g.id, g.firstname, g.lastname, g.email
HAVING COUNT(b.id) > 1
ORDER BY booking_count DESC, g.id;
```
Output:
```
id  firstname  lastname  email                    booking_count
1   Rahul      Verma     rahul.verma@example.com  2
2   Meera      Nair      meera.nair@example.com   2
6   Daniel     Joseph    daniel.joseph@example.com 2
```

## Q3 - Rooms free 2026-03-12 to 2026-03-14 morning
```sql
SELECT r.id, r.room_number, r.room_type
FROM rooms r
WHERE NOT EXISTS (
    SELECT 1 FROM bookings b
    WHERE b.room_id = r.id
      AND LOWER(b.status) = 'confirmed'
      AND b.checkin < DATE '2026-03-14'
      AND b.checkout > DATE '2026-03-12'
)
ORDER BY r.id;
```
Output:
```
id  room_number  room_type
2   102          Double
3   103          Twin
4   201          Family
5   202          Suite
7   203          Single
```

## Q4 - Nights booked per room in March 2026
```sql
SELECT r.id, r.room_number, r.room_type,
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
```
Output:
```
id  room_number  room_type  nights_booked_in_march
1   101          Single     7
2   102          Double     3
3   103          Twin       0
4   201          Family     3
5   202          Suite      0
6   101          Double     1
7   203          Single     0
```

## A3 - Overlapping confirmed bookings (double-booking)
```sql
SELECT a.id AS booking_a, b.id AS booking_b, a.room_id,
       a.checkin AS a_in, a.checkout AS a_out, b.checkin AS b_in, b.checkout AS b_out
FROM bookings a
JOIN bookings b ON a.room_id = b.room_id AND a.id < b.id
WHERE LOWER(a.status) = 'confirmed' AND LOWER(b.status) = 'confirmed'
  AND a.checkin < b.checkout AND b.checkin < a.checkout;
```
Output:
```
booking_a  booking_b  room_id  a_in        a_out       b_in        b_out
1          2          1        2026-03-10  2026-03-14  2026-03-12  2026-03-15
```
Interpretation: room 1 is sold to two guests for overlapping nights (BUG-DATA-01, P0).

## A11 - Deposit marked paid but payment failed (and no captured payment)
```sql
SELECT b.id, b.depositpaid, b.totalprice, p.id AS payment_id, p.amount, p.status AS payment_status
FROM bookings b
JOIN payments p ON p.booking_id = b.id
WHERE b.depositpaid = TRUE
GROUP BY b.id, b.depositpaid, b.totalprice, p.id, p.amount, p.status
HAVING p.status = 'failed'
   AND NOT EXISTS (SELECT 1 FROM payments p2 WHERE p2.booking_id = b.id AND p2.status = 'captured');
```
Output:
```
id  depositpaid  totalprice  payment_id  amount  payment_status
11  t            4000        8           4000    failed
```
Interpretation: booking 11 says deposit paid, but the only payment failed (BUG-DATA-02, P1).
