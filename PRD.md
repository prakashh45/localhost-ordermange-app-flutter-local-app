# Tap Tally MVP: Product Requirements

Date: 30 December 2026. Status: **for review. No development until approved.**

## 1. Goal

One simple app for any hotel, bar, restaurant or cafe to **bill, manage stock, keep customer and supplier records, and see how the business is doing**.

Rules for every feature:

1. **Fewest taps.** A take away bill should take 3 steps: pick items, pick payment, save.
2. **Fewest cloud reads and writes.** The app works on the phone and uses Firebase only for login and backup.
3. **Works without internet.**

One user (the owner or cashier), one Android phone.

## 2. Features

Status: **Have** = already in the app. **Change** = exists, needs work. **New** = to build.

### 2.1 Setup

| Feature | Status |
| --- | --- |
| Business name and logo | Have |
| No preloaded dishes | Change (code edited, not yet tested) |
| Add, edit, disable items and categories | Change (screen is hidden today) |
| Add and rename tables | Change (screen is hidden today) |

### 2.2 Billing

| Feature | Status |
| --- | --- |
| Order type: **Dine in, Take away, Delivery** | New |
| Dine in: choose table | Have |
| Take away: no table needed | New |
| Delivery: customer, phone, address, delivery charge | New |
| Delivery status: Preparing, Out, Delivered | New |
| Add items, change quantity, save draft | Have |
| Discount (amount or percent) | New |
| Payment: Cash, UPI, Card | Have |
| Payment: **Credit (pay later)** | New |
| Token number, resets daily | Have |
| Edit a saved bill, same number | Have |
| Cancel a saved bill, stock returns, record kept | New |
| Print, share and save PDF (58 mm, 80 mm, A4) | Have |

### 2.3 Stock

| Feature | Status |
| --- | --- |
| Stock goes down on each sale | Have |
| **Track stock on or off per item** | New |
| Stock in from a supplier, with purchase price | New |
| Manual correction with reason (damage, wastage) | New |
| Low stock list | Change |

Why the on/off switch matters: today a sale is blocked when stock runs out. That suits bottles, but not a dish cooked to order.

### 2.4 Customers

| Feature | Status |
| --- | --- |
| Save name, phone, address; search by phone | New |
| Order history of a customer | New |
| Credit balance and payments received | New |

A customer is optional except for delivery and credit.

### 2.5 Suppliers

| Feature | Status |
| --- | --- |
| Save name and phone | New |
| Purchase entry (items, quantity, price), which adds stock | New |
| Amount payable and payments made | New |

### 2.6 Analysis

| Feature | Status |
| --- | --- |
| Sales: today, week, month, chosen dates | Have |
| Totals by payment type | Have |
| Top items | Have |
| Sales by order type | New |
| Customer credit due and supplier dues | New |
| Stock value and low stock | New |
| Estimated gross profit (sale price minus last purchase price) | New |
| Export report as PDF | Have |

Profit shows only for items that have a purchase price.

### 2.7 Login, backup and settings

| Feature | Status |
| --- | --- |
| Google sign-in (optional, only for cloud backup) | New |
| Cloud backup and restore | New |
| File export and import | Have |
| Printer settings, help, privacy, terms, About | Have (text needs updating) |
| Footer `Built by Prakash Patil` | Have |

## 3. Low read and write plan

| Data | Where it lives | Cloud writes |
| --- | --- | --- |
| Every bill, stock change, payment | Phone database | None at the time of sale |
| One day's records | One cloud document per day | 1 per backup |
| Items, customers, suppliers | One cloud document each | Only when changed |

- Backup runs once a day, or when you press **Back up now**.
- Expected use: about **5 writes a day per business**, and no reads except during restore.
- Restore reads about one document per business day.
- Trade-off: if the phone is lost, sales since the last backup are lost.
- This design needs only the free Firebase plan. Confirm the current limits before launch.

## 4. Not in the MVP

Table QR scanning or guest self-ordering, multiple devices or staff logins, kitchen display, recipe or raw material stock, GST invoices, online payment gateway, Swiggy or Zomato connection, loyalty, table booking, ads.

## 5. Build order

Each step ends with a test on your phone and your approval.

| Step | Work |
| --- | --- |
| 1 | Test the no-dishes change; bring back item and table screens |
| 2 | Order types: dine in, take away, delivery; discount; cancel bill |
| 3 | Customers and credit |
| 4 | Suppliers, purchases, stock changes |
| 5 | New analysis screens |
| 6 | Firebase login, backup, restore |
| 7 | Privacy text, real application ID, Play testing |

Existing records are kept through every step.

Developer note: the database expects every order to have a table, and bill history hides orders that do not. Step 2 must fix this before take away works.

## 6. Please review

Answer these; my suggestion is in brackets.

1. Is credit (pay later) needed? [Yes]
2. Should bills show GST or tax? [No for MVP]
3. Does delivery mean your own delivery person, not Swiggy or Zomato? [Own]
4. Is one phone enough? [Yes]
5. Does "minimum read/write" mean low Firebase usage, as assumed here, or staff permissions? [Firebase usage]
6. Is losing up to one day of cloud backup acceptable? [Yes, with the Back up now button]
7. Printer width? [58 mm]
