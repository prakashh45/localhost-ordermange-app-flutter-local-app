# DESIGN.md: Tap Tally UI revamp (Flutter)

Reference image: `design/reference.png`. Where the image and `PROJECT_PLAN.md` differ, the plan decides what the app does and this file decides how it looks.

## 1. Brand

- App name (proposed): **Tap Tally**. Tagline: **Tap. Bill. Done.**
- Mood: modern, clean, fast, restaurant focused.
- Tap Tally branding appears on the app icon, splash screen and About screen.
- Inside the app and on receipts, show the **user's restaurant name and logo**.
- Footer on About and receipts: `Built by Prakash Patil`.

## 2. Colours

| Token | Hex | Use |
| --- | --- | --- |
| primary | #FF8A00 | Main buttons, active tab, highlights |
| primaryPressed | #E97800 | Pressed button |
| dark | #171717 | Header, secondary button, main text |
| background | #FFF5E9 | Screen background (cream) |
| surface | #FFFFFF | Cards, inputs |
| textSecondary | #6B7280 | Labels and hints |
| textOnDark | #FFFFFF | Text on dark or orange |
| success | #22C55E | Ready, available |
| error | #EF4444 | Errors, occupied, delete |
| warning | #F59E0B | Warnings |
| info | #3B82F6 | Information |
| border | #E9DED2 | Card and input borders |

## 3. Shape, type and spacing

- Radius: small 8, input 10, medium 12 (buttons), large 16 (cards), xl 24 (sheets and header curve).
- Card shadow: colour #171717 at 6% opacity, offset (0, 4), blur 16.
- Spacing scale: 4, 8, 12, 16, 24, 32. Screen padding 16.
- Font: **Inter**, bundled in assets so it works offline.
- Sizes: screen title 18 semibold, big amount 28 bold, section title 16 semibold, body 14, label 12.
- Money uses the ₹ symbol with Indian grouping, for example ₹1,12,360.

## 4. Flutter theme

Keep all values in `lib/theme/`. Screens must not hard-code colours.

```dart
import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFFFF8A00);
  static const primaryPressed = Color(0xFFE97800);
  static const dark = Color(0xFF171717);
  static const background = Color(0xFFFFF5E9);
  static const surface = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF6B7280);
  static const success = Color(0xFF22C55E);
  static const error = Color(0xFFEF4444);
  static const warning = Color(0xFFF59E0B);
  static const info = Color(0xFF3B82F6);
  static const border = Color(0xFFE9DED2);
}
```

## 5. Components

| Component | Style |
| --- | --- |
| Header | Dark, white title, rounded bottom corners; orange wave on Home only |
| Primary button | Orange, white semibold 16, radius 12, padding 14 x 20, at least 48 high |
| Secondary button | Dark, white text, same shape |
| Card | White, 1 px border, radius 16, padding 16, soft shadow |
| Input | White, 1 px border, radius 10, padding 12; orange border when focused |
| Filter chip | Selected: orange with white text. Other: white with dark text |
| Bottom navigation | White; active item orange, others grey; icon plus label |
| Quantity stepper | Minus, number, plus; each touch area at least 48 x 48 |
| Empty state | Faded icon, one line of text, one button |

## 6. Screens

| Screen | Layout | Phase |
| --- | --- | --- |
| Splash | Dark background, logo, tagline, small loader | 1 |
| First launch | Cream background, logo picker, restaurant name, Save button | 1 |
| Home | Header with restaurant name, today's sales and token count, sales chart, New Token button, offline status | 1 |
| New / edit token | Item list with quantity steppers, subtotal and total, primary button at bottom | 1 |
| Token preview | White receipt, faded logo behind, items and totals, Print and Share | 1 |
| Reports | Today / This week / This month chips, total, bar chart, top items, Export PDF | 1 |
| Settings | Logo and name card, then Business Details, Printer, Backup & Restore, Help & Support, About | 1 |
| Menu | Category chips, 3-column food cards, sticky cart bar | 2 |
| Cart | Item rows with steppers, totals, Proceed to Billing | 2 |
| Tables | 3-column grid, Available in green and Occupied in red, New Order button | 2 |

Bottom navigation in phase 1: Home, Tokens, Reports, More. Add Tables only with phase 2.

## 7. Changes from the reference image

- **No Logout:** the app has no accounts.
- **No "Payment Successful":** the app does not take payments. Show "Token saved".
- **No notification bell** until there is something to notify.
- **Totals are calculated** from the items. Do not copy the sample numbers.
- **Food photos are optional.** Show a placeholder icon when an item has none. Do not ship the images from the reference.

## 8. Receipt and PDF

- White paper, black text. No orange blocks, which print poorly on thermal printers.
- Order: logo, restaurant name, token number, date and time, items, totals, footer.
- Logo watermark behind the content at about 8% opacity, in greyscale. Check it on the real printer.
- Support the chosen paper width (58 mm, 80 mm or A4).

## 9. Readability

- White on orange has low contrast. Use it only for bold text of 16 or larger.
- On cream or white, do not use orange for small text.
- Show status with a word as well as a colour.
- Layouts must not break with large system fonts or on a 360 dp wide screen.

## 10. Questions for the developer

- Is phase 2 (menu, cart, tables) wanted now?
- Should GST be shown? If yes, the GST number, rate and invoice rules must be confirmed first, and the terms that say "not tax invoices" reviewed.
