// Captures the live UI evidence used in evidence/.
// Requires Playwright: npm install playwright && npx playwright install chromium
// Run from the repository root: node automation/take-screenshots.js
const path = require('path');
const { chromium } = require('playwright');

const EVIDENCE = path.join(__dirname, '..', 'evidence');
const shot = (page, name, fullPage = false) =>
  page.screenshot({ path: path.join(EVIDENCE, name), fullPage });

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1440, height: 900 } });

  // 1. Public homepage
  await page.goto('https://automationintesting.online/', { waitUntil: 'networkidle' });
  await page.waitForTimeout(2000);
  await shot(page, 'ui-homepage.png');
  console.log('saved ui-homepage.png');

  // 2. Booking form: open a room, then click Reserve Now to reveal the guest form
  await page.goto(
    'https://automationintesting.online/reservation/1?checkin=2026-12-06&checkout=2026-12-07',
    { waitUntil: 'networkidle' }
  );
  await page.waitForTimeout(1500);
  const reserve = page.getByRole('button', { name: 'Reserve Now' });
  if (await reserve.count()) {
    await reserve.first().click();
    await page.waitForTimeout(1200);
  }
  await shot(page, 'ui-booking-form.png');
  console.log('saved ui-booking-form.png');

  // 3. Admin login screen
  await page.goto('https://automationintesting.online/admin', { waitUntil: 'networkidle' });
  await page.waitForTimeout(1500);
  await shot(page, 'ui-admin.png');
  console.log('saved ui-admin.png');

  // 4. Admin dashboard (published demo credentials: admin / password)
  await page.fill('#username', 'admin');
  await page.fill('#password', 'password');
  await page.click('button[type="submit"]');
  await page.waitForTimeout(4000);
  await shot(page, 'ui-admin-authenticated.png');
  console.log('saved ui-admin-authenticated.png');

  await browser.close();
})();
