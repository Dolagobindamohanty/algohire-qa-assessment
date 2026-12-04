# SQL verification notes

- SQL written for PostgreSQL (FILTER, DATE literals, INTERVAL, EXCLUDE/regex syntax noted).
- Logic verified locally by running equivalent queries against the provided dataset using SQLite (Python sqlite3) on 2026-12-04.
- Outputs recorded as comments in `sql/queries.sql`.
- Key verified results: Q1 room 1 -> 2 confirmed / 17500; Q3 free rooms for 2026-03-12..14 morning = 2,3,4,5,7; Q4 March nights room 1 = 7.
- Data audit produced 21 findings (A1-A21) including overlapping bookings, orphan FKs, invalid dates, duplicate payments, bad status casing, invalid email, NULL/zero prices.
