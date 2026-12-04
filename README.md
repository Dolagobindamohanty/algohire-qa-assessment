# Algohire QA Engineer Take-Home Assessment

## Index
| Deliverable | Location |
|---|---|
| README (this file) | `README.md` |
| Report (Parts 1,2,4,6,7) | `report/report.md`, `report/report.pdf` |
| Test cases (Part 3, 35 cases) | `test-cases/test-cases.csv` |
| API collection (Part 4, 22 requests) | `api/collection.json` |
| SQL queries + audit (Part 5) | `sql/queries.sql` |
| Evidence (API logs, readbacks, notes) | `evidence/` |
| Automation (bonus, placeholder) | `automation/` |
| Walkthrough video (3 min max) | **TODO: add Google Drive/Loom link here (view access)** |

## Scope
- **Tested:** Restful-booker API (https://restful-booker.herokuapp.com) live with real requests; automationintesting.online public site inspected (structure/content/flows) and used for UI-vs-API comparison; provided booking DB audited with PostgreSQL-compatible SQL (logic verified locally with SQLite).
- **Not fully covered (time-boxed):** full cross-browser matrix, load/security testing (explicitly out of scope), deep accessibility audit beyond quick checks, long-run flake analysis.
- **Data safety:** only made-up test data used; no real PII. No load testing/scraping/attacks.

## Environment
- OS: Windows 11
- Date/time of testing: 2026-12-04 (local session)
- API tool: Python 3 + requests (curl-equivalent), Postman collection provided
- Browser: Chrome/Edge (Windows) for site inspection
- DB: PostgreSQL syntax (target: dbfiddle.uk / db-fiddle.com); query outputs verified via local SQLite run

## Video
**Walkthrough video (<=3 min):** TODO - record and paste Google Drive/Loom link with view access here and in submission form.
Suggested content: run chained API flow live and explain assertions, then reproduce BUG-API-02 (invalid date silently corrupted) or BUG-API-01.

## AI tools used (short note)
- Tool: OpenCode AI agent (GPT-5.4) used to help structure deliverables, draft SQL/test cases, and run scripted API calls.
- How checked: every API finding was verified by executing real requests against the live API and reading back stored responses; SQL results were verified by running queries against the provided dataset locally; report claims were cross-checked against saved evidence files.
- Human responsibility: review, run the walkthrough live, and confirm any UI observations you present as reproduced.

