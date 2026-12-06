# 3-Minute Walkthrough Script

> Detailed click-by-click guide: `VIDEO_DEMO.md`. Visual rehearsal storyboard: `video/storyboard.html`.

Target: 2:45-3:00. Assessment requirement: run chained API flow live and explain assertions, then reproduce your most important bug.

## 0:00-0:20 Intro
"Hi, I'm <your name>. This is my Algohire QA take-home submission. I tested the Restful-booker API, the automationintesting.online site, and the provided SQL dataset. I'll run my chained API flow live and explain its assertions, then reproduce my most important bug."

## 0:20-1:50 Chained API flow (Postman)
Import `api/collection.json`. Show collection variables `token` and `bookingId` are empty.

1. **POST /auth** - "Creates token with valid creds. Assertions: status 200, token exists and is a string, Content-Type is JSON, response time < 3000ms. Save token to variable."
2. **POST /booking** - "Creates booking. Assertions: status 200, bookingid is numeric, echoed firstname/dates match input. Save bookingId."
3. **GET /booking/{id}** - "Read-back confirms persistence. Assertions: 200, firstname/totalprice match."
4. **PUT /booking/{id}** - "Full update with Cookie token. Assertions: 200, lastname/totalprice updated."
5. **PATCH /booking/{id}** - "Partial update. Assertions: 200, firstname changed, lastname preserved (no unintended overwrite)."
6. **DELETE /booking/{id}** - "Delete with token. Assertion: 201 and body 'Created' (note: semantically odd for DELETE, but this is actual API behavior)."
7. **GET /booking/{id}** - "Confirm deletion. Assertion: 404."

Run collection/folder and show passes.

## 1:50-2:45 Most important bug (BUG-API-02)
"Most important bug: API silently corrupts invalid dates."
- Send POST /booking with `bookingdates.checkin="10-03-2026"`, `checkout="12-03-2026"`.
- Show response: 200 OK (accepted).
- GET the booking back: stored as `2026-10-03` / `2026-12-03` (day/month mangled).
- Say: "Expected 400 validation error requiring YYYY-MM-DD. Actual: accepted and silently corrupted. Severity Critical / Priority P0 because wrong stay dates are stored with no error, breaking availability and billing. Same validation gap also allows checkout before checkin (I show BUG-API-01 evidence in repo)."

## 2:45-3:00 Close
"All test cases, API evidence, SQL audit, and bug reports are in the public GitHub repo. I verified findings with live requests/read-backs and SQL on the provided dataset. Thank you."
