# Automation (bonus)

Small API smoke/chain test using Python + requests.

## What it covers
- Chained flow: auth -> create booking -> get -> put -> patch -> delete -> confirm 404
- Assertions: status codes, key body fields, content-type, response time, token/bookingId chaining

## Run
```powershell
cd D:\algohire-qa-assessment
python -m pip install requests
$env:RB_BASE_URL="https://restful-booker.herokuapp.com"
$env:RB_USERNAME="admin"
$env:RB_PASSWORD="password123"   # public demo credential; do not commit secrets
python automation/test_api_chain.py
```

Credentials are read from environment variables (`RB_USERNAME`, `RB_PASSWORD`).
