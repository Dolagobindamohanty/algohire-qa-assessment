# Live browser evidence - homepage (automationintesting.online)

Captured: 2026-12-06 (local session), Windows 11, via OpenCode browser tool.
URL: https://automationintesting.online/
Title: Restful-booker-platform demo

## Observed (interactive snapshot)
- "Check Availability & Book Your Stay" section with date inputs prefilled (checkin=06/12/2026, checkout=07/12/2026) and "Check Availability" button.
- "Send Us a Message" contact form: Name, Email, Phone, Subject, Message (textbox) + Submit.
- Navigation: Rooms, Booking, Amenities, Location, Contact, Admin.
- Room cards shown: Single (GBP 100/night, TV/WiFi/Safe), Double (GBP 150/night, TV/Radio/Safe), Suite (GBP 225/night, Radio/WiFi/Safe) with "Book now" links.
- Footer links include Admin panel, Cookie-Policy, Privacy-Policy, Mark Winteringham.
- Booking links resolve to /reservation/{id}?checkin=...&checkout=... (observed via DOM).

## Notes
- SPA (Next.js) renders client-side; initial load shows spinner before content.
