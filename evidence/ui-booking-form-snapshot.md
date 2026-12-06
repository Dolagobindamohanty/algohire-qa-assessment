# Live browser evidence - reservation/booking form

Captured: 2026-12-06 (local session), Windows 11.
URL: https://automationintesting.online/reservation/1?checkin=2026-12-06&checkout=2026-12-07

## Observed
- "Book This Room" calendar with month navigation (Today/Back/Next) and day buttons.
- "Reserve Now" click revealed booking form fields:
  - Firstname (text)
  - Lastname (text)
  - Email (text)
  - Phone (text)
- Buttons: "Reserve Now", "Cancel".
- Similar rooms shown (Double, Suite) with "View Details".

## Risk/observation
- Form fields accept free text (type=text for email/phone/name) - client-side constraints not evident from DOM alone; server-side validation must be verified.
- Reservation URL includes checkin/checkout query params (can be manipulated).
