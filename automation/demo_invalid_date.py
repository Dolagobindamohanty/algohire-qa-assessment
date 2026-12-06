"""
Live demo for the walkthrough video: BUG-API-02 (invalid dates silently corrupted).

Usage:
    python automation/demo_invalid_date.py

It creates one booking with day-month-year dates, reads it back to show the
corruption, then deletes the booking so the public demo API is left clean.
"""
import json
import os

import requests

BASE = os.environ.get("RB_BASE_URL", "https://restful-booker.herokuapp.com")
USERNAME = os.environ.get("RB_USERNAME", "admin")
PASSWORD = os.environ.get("RB_PASSWORD", "password123")  # public demo credential

BOOKING = {
    "firstname": "QA",
    "lastname": "DateBug",
    "totalprice": 123,
    "depositpaid": True,
    "bookingdates": {"checkin": "10-03-2026", "checkout": "12-03-2026"},
    "additionalneeds": "none",
}


def show(title, response):
    print(f"\n=== {title} ===")
    print(f"{response.request.method} {response.url}")
    print(f"Status: {response.status_code}   Time: {response.elapsed.total_seconds() * 1000:.0f} ms")
    print("Body:")
    try:
        print(json.dumps(response.json(), indent=2))
    except ValueError:
        print(response.text)


def main():
    print("BUG-API-02 demo: invalid date format accepted and silently corrupted")

    print("\n--- Request payload sent to POST /booking ---")
    print(json.dumps(BOOKING, indent=2))

    created = requests.post(f"{BASE}/booking", json=BOOKING, timeout=30)
    show("1) POST /booking (invalid dates '10-03-2026' / '12-03-2026')", created)

    booking_id = created.json().get("bookingid")
    if not booking_id:
        print("No bookingid returned - stopping.")
        return

    readback = requests.get(f"{BASE}/booking/{booking_id}", timeout=30)
    show(f"2) GET /booking/{booking_id} (read back what was stored)", readback)

    stored = readback.json().get("bookingdates", {})
    print("\n--- What the API stored ---")
    print(f"Input checkin : {BOOKING['bookingdates']['checkin']}  -> stored: {stored.get('checkin')}")
    print(f"Input checkout: {BOOKING['bookingdates']['checkout']} -> stored: {stored.get('checkout')}")
    print("Verdict: 200 OK, but day/month are swapped and no validation error was raised.")

    # Clean up so the demo leaves no stray booking behind.
    auth = requests.post(
        f"{BASE}/auth",
        json={"username": USERNAME, "password": PASSWORD},
        timeout=30,
    )
    token = auth.json().get("token")
    if token:
        deleted = requests.delete(
            f"{BASE}/booking/{booking_id}",
            headers={"Cookie": f"token={token}"},
            timeout=30,
        )
        print(f"\nCleanup: DELETE /booking/{booking_id} -> {deleted.status_code} {deleted.text}")
    else:
        print("\nCleanup skipped: could not obtain auth token.")


if __name__ == "__main__":
    main()
