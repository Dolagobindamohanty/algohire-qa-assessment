# Automation (bonus)

Small API smoke/chain test using Python + requests, plus helper scripts that regenerate the UI and SQL evidence.

## What it covers
- Chained flow: auth -> create booking -> get -> put -> patch -> delete -> confirm 404
- Assertions: status codes, key body fields, content-type, response time, token/bookingId chaining

## Run the API chain
```powershell
cd D:\algohire-qa-assessment
python -m pip install requests
$env:RB_BASE_URL="https://restful-booker.herokuapp.com"
$env:RB_USERNAME="admin"
$env:RB_PASSWORD="password123"   # public demo credential; do not commit secrets
python automation/test_api_chain.py
```

Credentials are read from environment variables (`RB_USERNAME`, `RB_PASSWORD`).

## Regenerate evidence (optional)
```powershell
npm install playwright
npx playwright install chromium
node automation/take-screenshots.js        # evidence/ui-*.png
node automation/dbfiddle-screenshots.js    # evidence/dbfiddle-*.png
```
`dbfiddle-screenshots.js` opens a public db<>fiddle PostgreSQL 16 fiddle, loads the
assessment schema/data, runs Q1-Q4 then A3/A11, and saves the result grids.
