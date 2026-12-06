# Algohire QA Engineer Take-Home Assessment

## Index
| Deliverable | Location |
|---|---|
| README (this file) | `README.md` |
| Report (Parts 1,2,4,6,7) | `report/report.md`, `report/report.pdf` |
| Test cases (Part 3, 35 cases) | `test-cases/test-cases.csv` |
| API collection (Part 4, 22 requests) | `api/collection.json` |
| SQL queries + audit (Part 5) | `sql/queries.sql` |
| Evidence (API logs, Newman results, dbfiddle outputs, UI screenshots) | `evidence/` |
| Automation (bonus: API chain test, demo + screenshot helpers) | `automation/` |
| Video recording guide + rehearsal storyboard | `VIDEO_DEMO.md`, `video/storyboard.html` |
| Walkthrough video (3 min max) | https://drive.google.com/file/d/12ggDsjG49Z-wesqGZRYIhzRbzeoVzk9m/view?usp=drive_link (view access) |

## Scope
- **Tested:** Restful-booker API (https://restful-booker.herokuapp.com) live with real requests; automationintesting.online public site inspected (structure/content/flows) and used for UI-vs-API comparison; provided booking DB audited with PostgreSQL SQL executed on db<>fiddle (PostgreSQL 16).
- **Not fully covered (time-boxed):** full cross-browser matrix, load/security testing (explicitly out of scope), deep accessibility audit beyond quick checks, long-run flake analysis.
- **Data safety:** only made-up test data used; no real PII. No load testing/scraping/attacks.

## Environment
- OS: Windows 11
- Date/time of testing: 2026-12-04 to 2026-12-06 (local sessions)
- API tool: Python 3 + requests (curl-equivalent), Postman collection provided
- Browser: Chrome/Edge (Windows) for site inspection
- DB: PostgreSQL 16 on db<>fiddle (https://dbfiddle.uk/); query outputs saved in `evidence/sql-dbfiddle-outputs.md`

## Evidence map
| File | What it shows |
|---|---|
| `evidence/newman-results.json` | Full 22-request Newman run: 45 assertions, 0 failures |
| `evidence/chain-log.json` | 7-step chained booking flow (create → read → update → patch → delete → confirm 404) |
| `evidence/api-readbacks.json` | Read-back of created/updated booking values from the live API |
| `evidence/api-auth-tests.json` | Auth negative cases (wrong/missing credentials) |
| `evidence/api-exploration-results.json` | Initial API exploration responses |
| `evidence/sql-dbfiddle-outputs.md` | PostgreSQL outputs for Q1–Q4, A3 (double-booking), A11 (failed payment marked paid) |
| `evidence/dbfiddle-q1-q4.png` | db<>fiddle screenshot: Q1–Q4 result grids (PostgreSQL 16) |
| `evidence/dbfiddle-a3-a11.png` | db<>fiddle screenshot: A3 overlap and A11 deposit/payment mismatch |
| `evidence/ui-homepage.png` | Public homepage (Shady Meadows B&B) |
| `evidence/ui-booking-form.png` | Room booking form (Firstname/Lastname/Email/Phone) after Reserve Now |
| `evidence/ui-admin.png` | Admin login screen |
| `evidence/ui-admin-authenticated.png` | Admin dashboard after login (rooms list) |
| `evidence/*-snapshot.md` | Text snapshots of the same pages (accessible without opening images) |

## How to reproduce
```bash
# API collection (demo password is the published default, see report)
newman run api/collection.json -e api/environment.json --env-var "password=$RB_PASSWORD"

# Bonus automation (Python 3 + requests)
RB_PASSWORD=... python automation/test_api_chain.py

# Bug demo used in the video (creates, reads back, deletes its own booking)
python automation/demo_invalid_date.py

# Screenshots (Node + Playwright) and SQL evidence
node automation/take-screenshots.js
node automation/dbfiddle-screenshots.js
```
For SQL, paste `sql/queries.sql` into db<>fiddle with engine **PostgreSQL 16**.

## Video
**Walkthrough video (<=3 min):** https://drive.google.com/file/d/12ggDsjG49Z-wesqGZRYIhzRbzeoVzk9m/view?usp=drive_link (view access)

Suggested content: run chained API flow live and explain assertions, then reproduce BUG-API-02 (invalid date silently corrupted) or BUG-API-01.

## AI tools used (short note)
- Tool: OpenCode AI agent (GPT-5.4) used to help structure deliverables, draft SQL/test cases, and run scripted API calls.
- How checked: every API finding was verified by executing real requests against the live API and reading back stored responses; SQL results were executed on db<>fiddle (PostgreSQL 16); report claims were cross-checked against saved evidence files.
- Human responsibility: review, run the walkthrough live, and confirm any UI observations you present as reproduced.

