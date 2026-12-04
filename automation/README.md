# Automation (bonus)

Not fully implemented in this pass due to time-boxing. Recommended next step:
- Add Playwright tests for TC-003 (booking happy path), TC-004 (empty validation), TC-018/019 (admin auth).
- Or add a small pytest + requests suite that runs the chained API flow (see `api/collection.json`).

Run pattern (if added):
- `npm install && npx playwright test` (UI)
- `pytest -q` (API)
Credentials must be read from environment variables (never committed).
