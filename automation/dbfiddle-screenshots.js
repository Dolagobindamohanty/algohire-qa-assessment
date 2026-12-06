const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const EVIDENCE = 'D:/algohire-qa-assessment/evidence';

const schema = `CREATE TABLE rooms (id INT PRIMARY KEY, room_number TEXT, room_type TEXT, beds INT, price_per_night INT, accessible BOOLEAN);
CREATE TABLE guests (id INT PRIMARY KEY, firstname TEXT, lastname TEXT, email TEXT, phone TEXT, created_at DATE);
CREATE TABLE bookings (id INT PRIMARY KEY, room_id INT, guest_id INT, checkin DATE, checkout DATE, totalprice INT, depositpaid BOOLEAN, status TEXT, created_at TIMESTAMP);
CREATE TABLE payments (id INT PRIMARY KEY, booking_id INT, amount INT, kind TEXT, status TEXT, paid_at TIMESTAMP);
CREATE TABLE messages (id INT PRIMARY KEY, guest_id INT, subject TEXT, created_at TIMESTAMP, is_read BOOLEAN);
INSERT INTO rooms VALUES
(1,'101','Single',1,2500,FALSE),(2,'102','Double',2,4000,TRUE),(3,'103','Twin',2,3800,FALSE),
(4,'201','Family',4,6500,TRUE),(5,'202','Suite',2,NULL,FALSE),(6,'101','Double',2,4000,FALSE),(7,'203','Single',1,0,FALSE);
INSERT INTO guests VALUES
(1,'Rahul','Verma','rahul.verma@example.com','9800000001','2026-01-04'),
(2,'Meera','Nair','meera.nair@example.com','9800000002','2026-01-09'),
(3,'Arjun','Mehta','arjun.mehta@example.com',NULL,'2026-01-15'),
(4,'Rahul','Verma','Rahul.Verma@example.com','9800000001','2026-01-20'),
(5,'Fatima','Khan','fatima.khanexample.com','9800000005','2026-02-01'),
(6,'Daniel','Joseph','daniel.joseph@example.com','9800000006','2026-02-11'),
(7,'Priya','Iyer','priya.iyer@example.com','9800000007','2026-02-14'),
(8,'Sameer','Ali','sameer.ali@example.com','9800000008','2026-02-25');
INSERT INTO bookings VALUES
(1,1,1,'2026-03-10','2026-03-14',10000,TRUE,'confirmed','2026-02-01 10:00'),
(2,1,2,'2026-03-12','2026-03-15',7500,TRUE,'confirmed','2026-02-03 11:30'),
(3,2,3,'2026-03-05','2026-03-03',8000,FALSE,'confirmed','2026-02-04 09:15'),
(4,3,4,'2026-03-20','2026-03-20',3800,FALSE,'confirmed','2026-02-06 16:00'),
(5,4,6,'2026-02-10','2026-02-13',19500,TRUE,'confirmed','2026-02-20 12:00'),
(6,9,7,'2026-03-08','2026-03-09',2500,TRUE,'confirmed','2026-02-15 08:45'),
(7,2,42,'2026-03-18','2026-03-21',12000,TRUE,'confirmed','2026-02-16 14:20'),
(8,4,2,'2026-03-25','2026-03-28',21000,TRUE,'Confirmed','2026-02-18 19:05'),
(9,3,8,'2026-03-12','2026-03-14',7600,TRUE,'cancelled','2026-02-22 07:40'),
(10,2,1,'2026-04-02','2026-04-04',8000,FALSE,'confirmed','2026-02-26 21:10'),
(11,6,6,'2026-03-12','2026-03-13',4000,TRUE,'confirmed','2026-02-27 10:00');
INSERT INTO payments VALUES
(1,1,10000,'charge','captured','2026-02-01 10:02'),(2,2,7500,'charge','captured','2026-02-03 11:31'),
(3,2,7500,'charge','captured','2026-02-03 11:31'),(4,5,19500,'charge','captured','2026-02-20 12:01'),
(5,8,25000,'charge','captured','2026-02-18 19:06'),(6,9,7600,'charge','captured','2026-02-22 07:41'),
(7,15,4000,'charge','captured','2026-02-24 13:00'),(8,11,4000,'charge','failed','2026-02-27 10:01'),
(9,6,2500,'charge','captured','2026-02-15 08:40');
INSERT INTO messages VALUES
(1,2,'Late check-in','2026-02-03 12:00',TRUE),(2,1,'Parking','2026-02-02 09:00',FALSE),
(3,99,'Refund request','2026-02-23 18:30',FALSE),(4,8,'Cancellation','2026-02-22 07:45',TRUE);`;

const q1 = `SELECT r.id, r.room_number, r.room_type,
       COUNT(b.id) FILTER (WHERE LOWER(b.status) = 'confirmed') AS confirmed_booking_count,
       COALESCE(SUM(b.totalprice) FILTER (WHERE LOWER(b.status) = 'confirmed'), 0) AS total_booked_value
FROM rooms r LEFT JOIN bookings b ON b.room_id = r.id
GROUP BY r.id, r.room_number, r.room_type ORDER BY r.id;`;

const q2 = `SELECT g.id, g.firstname, g.lastname, g.email, COUNT(b.id) AS booking_count
FROM guests g JOIN bookings b ON b.guest_id = g.id
GROUP BY g.id, g.firstname, g.lastname, g.email
HAVING COUNT(b.id) > 1 ORDER BY booking_count DESC, g.id;`;

const q3 = `SELECT r.id, r.room_number, r.room_type FROM rooms r
WHERE NOT EXISTS (SELECT 1 FROM bookings b WHERE b.room_id = r.id
  AND LOWER(b.status) = 'confirmed' AND b.checkin < DATE '2026-03-14' AND b.checkout > DATE '2026-03-12')
ORDER BY r.id;`;

const q4 = `SELECT r.id, r.room_number, r.room_type,
       COALESCE(SUM(GREATEST((LEAST(b.checkout, DATE '2026-04-01') - GREATEST(b.checkin, DATE '2026-03-01')), 0))
                FILTER (WHERE LOWER(b.status) = 'confirmed'), 0) AS nights_booked_in_march
FROM rooms r LEFT JOIN bookings b ON b.room_id = r.id
GROUP BY r.id, r.room_number, r.room_type ORDER BY r.id;`;

const a3 = `SELECT a.id AS booking_a, b.id AS booking_b, a.room_id,
       a.checkin AS a_in, a.checkout AS a_out, b.checkin AS b_in, b.checkout AS b_out
FROM bookings a JOIN bookings b ON a.room_id = b.room_id AND a.id < b.id
WHERE LOWER(a.status) = 'confirmed' AND LOWER(b.status) = 'confirmed'
  AND a.checkin < b.checkout AND b.checkin < a.checkout;`;

const a11 = `SELECT b.id, b.depositpaid, b.totalprice, p.id AS payment_id, p.amount, p.status AS payment_status
FROM bookings b JOIN payments p ON p.booking_id = b.id
WHERE b.depositpaid = TRUE
GROUP BY b.id, b.depositpaid, b.totalprice, p.id, p.amount, p.status
HAVING p.status = 'failed'
   AND NOT EXISTS (SELECT 1 FROM payments p2 WHERE p2.booking_id = b.id AND p2.status = 'captured');`;

async function fillEditor(page, index, text) {
  const ed = page.locator('.cm-content').nth(index);
  await ed.click();
  await page.keyboard.press('Control+A');
  await page.keyboard.insertText(text);
  await page.waitForTimeout(300);
}

async function runAndCapture(page, sql, outName) {
  await page.goto('https://dbfiddle.uk/zIVGRkbv', { waitUntil: 'domcontentloaded', timeout: 60000 });
  await page.waitForTimeout(3500);
  await fillEditor(page, 0, sql);
  const count = await page.locator('.cm-content').count();
  for (let i = 1; i < count; i++) await fillEditor(page, i, '');
  await page.getByRole('button', { name: 'run', exact: true }).click();
  await page.waitForTimeout(6000);

  const result = await page.evaluate(() => {
    const tables = [...document.querySelectorAll('table')].map(t => t.innerText);
    const err = document.body.innerText.match(/ERROR:[^\n]*/g);
    return { tables, err };
  });
  console.log(outName, JSON.stringify(result));

  // Screenshot the editor + results region.
  await page.screenshot({ path: path.join(EVIDENCE, outName), fullPage: true });
  console.log('saved', outName);
  return result;
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1500, height: 1100 } });

  const all = [schema, q1, q2, q3, q4].join('\n\n');
  await runAndCapture(page, all, 'dbfiddle-q1-q4.png');

  const audit = [schema, a3, a11].join('\n\n');
  await runAndCapture(page, audit, 'dbfiddle-a3-a11.png');

  await browser.close();
})();
