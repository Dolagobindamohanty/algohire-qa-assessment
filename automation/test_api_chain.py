import os
import time
import requests

BASE = os.getenv("RB_BASE_URL", "https://restful-booker.herokuapp.com")
USERNAME = os.getenv("RB_USERNAME", "admin")
PASSWORD = os.getenv("RB_PASSWORD", "password123")  # public demo default; override via env

def check(name, cond, detail=""):
    if not cond:
        raise AssertionError(f"{name} failed. {detail}")
    print(f"[PASS] {name}")


def main():
    s = requests.Session()
    s.headers.update({"Accept": "application/json"})

    # 1. Auth
    t0 = time.time()
    r = s.post(f"{BASE}/auth", json={"username": USERNAME, "password": PASSWORD}, timeout=15)
    ms = (time.time() - t0) * 1000
    body = r.json()
    check("auth status 200", r.status_code == 200, r.text)
    check("auth has token", isinstance(body.get("token"), str) and len(body["token"]) > 0, str(body))
    check("auth content-type json", "application/json" in r.headers.get("Content-Type", ""))
    check("auth response time < 3000ms", ms < 3000, f"{ms:.0f}ms")
    token = body["token"]

    # 2. Create booking
    payload = {
        "firstname": "Road", "lastname": "Map", "totalprice": 150, "depositpaid": True,
        "bookingdates": {"checkin": "2026-04-10", "checkout": "2026-04-12"},
        "additionalneeds": "Breakfast"
    }
    r = s.post(f"{BASE}/booking", json=payload, timeout=15)
    created = r.json()
    check("create status 200", r.status_code == 200, r.text)
    check("create has bookingid", isinstance(created.get("bookingid"), int), str(created))
    check("create echoes firstname", created["booking"]["firstname"] == "Road", str(created))
    booking_id = created["bookingid"]

    # 3. Read back
    r = s.get(f"{BASE}/booking/{booking_id}", timeout=15)
    got = r.json()
    check("get status 200", r.status_code == 200, r.text)
    check("get firstname matches", got.get("firstname") == "Road", str(got))

    # 4. Update
    updated = {**payload, "lastname": "Updated", "totalprice": 200, "depositpaid": False,
               "bookingdates": {"checkin": "2026-04-11", "checkout": "2026-04-13"}, "additionalneeds": "Lunch"}
    r = s.put(f"{BASE}/booking/{booking_id}", json=updated, headers={"Cookie": f"token={token}"}, timeout=15)
    check("put status 200", r.status_code == 200, r.text)
    check("put lastname updated", r.json().get("lastname") == "Updated", r.text)

    # 5. Partial update
    r = s.patch(f"{BASE}/booking/{booking_id}", json={"firstname": "Patched"}, headers={"Cookie": f"token={token}"}, timeout=15)
    patched = r.json()
    check("patch status 200", r.status_code == 200, r.text)
    check("patch firstname changed", patched.get("firstname") == "Patched", r.text)
    check("patch lastname preserved", patched.get("lastname") == "Updated", r.text)

    # 6. Delete
    r = s.delete(f"{BASE}/booking/{booking_id}", headers={"Cookie": f"token={token}"}, timeout=15)
    check("delete status 201", r.status_code == 201, f"status={r.status_code} body={r.text}")

    # 7. Confirm gone
    r = s.get(f"{BASE}/booking/{booking_id}", timeout=15)
    check("confirm deleted 404", r.status_code == 404, f"status={r.status_code} body={r.text}")

    print(f"\nAll checks passed. booking_id={booking_id} cleaned up.")


if __name__ == "__main__":
    main()
