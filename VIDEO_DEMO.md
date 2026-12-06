# Video recording guide (3 minutes)

This is the detailed, click-by-click companion to `VIDEO_SCRIPT.md`.
A visual version is in `video/storyboard.html` — open it in a browser and keep it
on a second monitor while recording.

---

## 1. Where to go

Open **two PowerShell windows** at the repo:

```powershell
cd D:\algohire-qa-assessment
```

| Window | Used for |
|---|---|
| Terminal A | the 7-step chained flow (Newman) |
| Terminal B | the invalid-date bug demo (Python) |

Optional tabs to have open:
- Repo: https://github.com/Dolagobindamohanty/algohire-qa-assessment
- API docs: https://restful-booker.herokuapp.com/apidoc/index.html
- Site: https://automationintesting.online/

> **Recommended:** demo the chain with **Newman**. It is the Postman collection
> runner, it prints every assertion on screen, and it cannot fumble an ID or a
> token mid-take. If the assessment insists on the Postman GUI, use the
> alternative in section 5.

### Before you hit record

1. Terminal font size 16–18, window about 1280×720 or larger.
2. Close Slack/Teams/email notifications.
3. Test the mic for 5 seconds.
4. Run the chain once as a rehearsal, then record (it creates and deletes its own booking).
5. Do not show real personal data. The demo uses only `QA` / `DateBug` / `test@example.com`.

---

## 2. Exact commands

Terminal A (chained flow):

```powershell
newman run api/collection.json -e api/environment.json --env-var "password=password123" --folder "Chained Flow (6+ dependent requests)"
```

Terminal B (bug):

```powershell
python automation/demo_invalid_date.py
```

Expected timing: chain ≈ 3–8 s on screen; bug script ≈ 3–5 s.

---

## 3. Word-for-word narration

### 0:00–0:18 — Intro (camera or terminal visible)

> "Hi, I'm **[your name]**. This is my Algohire QA take-home submission. I tested the **Restful-booker API live**, the **automationintesting.online** website, and the **provided booking database** with PostgreSQL. I'll run my **seven-step chained API flow** live and explain the assertions, then reproduce my **highest-priority bug**."

### 0:18–0:30 — Start the chain

Press Enter in Terminal A.

> "This is my Postman collection running through Newman. The seven requests are chained with collection variables: the token from step one and the booking ID from step two feed the later requests."

### 0:30–1:35 — Walk the output as it appears

> "**Step 1, authentication:** asserts **200**, a **token exists and is a string**, the content type is **JSON**, and the response is **under three seconds** — this demo API is often slow, so response time is a real assertion."
>
> "**Step 2, create booking:** asserts **200**, a **numeric booking ID**, and that firstname and dates are **echoed back correctly**. It saves the ID for the next steps."
>
> "**Step 3, read back:** proves the booking was **actually persisted**, not just returned in the create response."
>
> "**Step 4, PUT:** full update. Asserts lastname and price changed."
>
> "**Step 5, PATCH:** partial update. Asserts firstname changed **and lastname was preserved** — this is the assertion that catches accidental overwrites."
>
> "**Step 6, DELETE:** asserts **201** with body **Created**. That is unusual for DELETE, but it is the actual documented behaviour of this API."
>
> "**Step 7, GET again:** asserts **404**, proving the booking is really gone."
>
> "**Twenty-seven assertions, zero failures.**"

### 1:35–2:45 — The bug (switch to Terminal B)

Press Enter.

> "Now my most important bug: **the API silently corrupts invalid dates**."
>
> "The request sends check-in **10-03-2026** and check-out **12-03-2026** — day-month-year, **not** the required ISO format."
>
> "The API returns **200 OK** instead of a **400 validation error**, and creates a booking."
>
> "Reading it back, the stored dates are **2026-10-03** and **2026-12-03** — **day and month are swapped**."
>
> "Expected: reject the request with a 400. Actual: accept it and silently store the wrong stay dates, with no error to the guest."
>
> "That is **P0**: wrong dates flow into availability, pricing, and confirmation emails. The same missing validation also allows **checkout before check-in**, which is **BUG-API-01** in the repo."
>
> "The script deletes the test booking at the end, so the public demo API is left clean."

### 2:45–3:00 — Close

> "The test cases, API collection, SQL audit, bug reports, and this evidence are all in my public GitHub repo. Thank you."

---

## 4. What you will see (real output from this repo)

Chain (IDs vary per run):

```
1. Auth - CreateToken                 200 OK      √ 4 assertions
2. Create Booking                     200 OK      √ 6 assertions
3. Get Booking (read back)            200 OK      √ 4 assertions
4. Update Booking (PUT)               200 OK      √ 4 assertions
5. Partial Update (PATCH)             200 OK      √ 4 assertions
6. Delete Booking                     201 Created √ 3 assertions
7. Confirm Deleted (GET => 404)       404 Not Found √ 2 assertions

requests 7   failed 0   assertions 27   failed 0
```

Bug demo:

```
Input checkin : 10-03-2026  -> stored: 2026-10-03
Input checkout: 12-03-2026 -> stored: 2026-12-03
Verdict: 200 OK, but day/month are swapped and no validation error was raised.
Cleanup: DELETE /booking/<id> -> 201 Created
```

If you see a Node `DeprecationWarning` at the top of the Newman output, ignore it —
it is a Newman dependency warning, not a test failure.

---

## 5. Postman GUI alternative (if you prefer the app)

1. Open Postman → **Import** → drop both `api/collection.json` and `api/environment.json`.
2. Top-right environment selector → **Restful-Booker Local**.
3. Open the environment → set **`password`** = `password123` → **Save**.
4. Left sidebar → collection → folder **Chained Flow (6+ dependent requests)** → **Run** → **Run**.
5. To explain assertions, open request 1, click the **Tests** tab, then step through requests 1–7 **individually** (Send + Tests tab each time). This is slower but shows the scripts.
6. For the bug:
   - Open **E2. Create booking with invalid date format (corruption)** → **Send**.
   - Copy `bookingid` from the response.
   - Open a new request: `GET https://restful-booker.herokuapp.com/booking/<bookingid>` → **Send**.
   - Point at `checkin: 2026-10-03`, `checkout: 2026-12-03`.

Note: Postman's collection runner hides per-request assertions in the summary, so the
**one-by-one** approach is better for the video than Run-folder.

---

## 6. Recording and upload

- Windows: **Win + Alt + R** (Xbox Game Bar) records the active window, or use OBS.
- Loom: https://www.loom.com/ → New video → Screen + mic → record → share.
- Keep it **under 3:00**. If you overrun, cut the intro, not the bug.
- Upload to Google Drive/Loom with **"anyone with the link can view"**, then paste the link into:
  - `README.md` line 13 (the index table), and
  - `README.md` line 59 (the Video section).

```powershell
cd D:\algohire-qa-assessment
git add README.md
git commit -m "Add walkthrough video link"
git push origin main
```

---

## 7. Do / don't

| Do | Don't |
|---|---|
| Say "Newman is running my Postman collection" | Claim the GUI was used if you used Newman |
| Show the real stored dates | Read from the report only — show the live response |
| Call the bug P0 and explain impact | Call it a UI bug; it is server-side validation |
| Mention the cleanup delete | Leave stray test bookings on the public API |
| Keep made-up data (`QA`, `DateBug`) | Show real names, emails, tokens, or passwords on screen |
