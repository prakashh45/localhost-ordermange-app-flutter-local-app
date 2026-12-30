# Restaurant token app: Play Store plan

Date: 12 December 2026. Developer: Prakash Patil.

## 1. Requirement

I have built a restaurant token app for one client in Flutter. It stores data in localStorage. I want to publish it on the Google Play Store and earn from Google ads, using open-source tools.

1. **First launch:** the user enters the restaurant name and uploads a logo.
2. **Settings:** the user can change the name and logo later. The app uses them everywhere.
3. **Top bar:** shows the restaurant name.
4. **Tokens:** the user can create a token and edit it.
5. **Token print:** the token is saved or printed as a PDF, with the logo as a background.
6. **Daily review:** the day's tokens can be reviewed and saved as a PDF on the device.
7. **Footer:** shows "Built by Prakash Patil".

## 2. Key decisions

Keep the existing Flutter code and build the Android app from it. No rewrite or wrapper tool is needed.

| Decision | Choice | Reason |
| --- | --- | --- |
| One client or many | One general app for any restaurant | Name and logo are entered by the user |
| Data storage | Move off localStorage | An Android app needs its own storage for tokens |
| Open source | Open-source libraries for the app | Google's ad SDK and the Play Store are not open source |
| Ads | A small AdMob banner, never on the token or PDF | Ads near buttons cause accidental clicks |
| Footer | Fixed text, not editable by the user | It is the developer's credit |

Still to agree with the client: whether ads are acceptable, who owns the app and who receives the ad income.

## 3. Changes to make

| Feature | What to build | Flutter package |
| --- | --- | --- |
| Saved data | Name and logo path in settings storage; tokens in a database | shared_preferences, sqflite |
| Old data | Copy existing data to the new storage. A Play Store install starts empty, so a web user also needs export and import | own code |
| First launch | Setup screen for name and logo, shown until both are saved | image_picker |
| Settings | Change name and logo; shrink large images before saving | image_picker |
| Top bar | Read the saved restaurant name | own code |
| Token editing | Edit details, keep the same token number, record the edit time | own code |
| Token PDF | Faded logo behind the text, sized for the printer paper | pdf |
| Daily review | Pick a date, see all tokens and totals, export a PDF | pdf |
| Save and print | Save the PDF on the phone, then open the print or share menu | printing, path_provider |
| Backup | Export and import all data | own code |
| Ads | Banner ad | google_mobile_ads |

Test early:

- Code that uses `dart:html` or `window.localStorage` directly will not build for Android.
- Marathi or Hindi text can come out broken in the `pdf` package. If needed, draw the token as an image and place that in the PDF.

## 4. Help, legal and support screens (under Settings)

| Screen | Content |
| --- | --- |
| User manual | Section 8 below |
| Privacy policy | Section 7 below |
| Terms of use | Section 7 below |
| Contact developer | Prakash Patil, +91 88505 35237 (tap to call), [support email] |
| About | App version, "Built by Prakash Patil", open-source licences |

## 5. Google ads and Play Store

- **Developer account:** US$25 once.
- **Testing:** a new personal account needs a closed test with 12 testers for 14 days in a row before public release. https://support.google.com/googleplay/android-developer/answer/14151465
- **Android version:** target Android 16 (API level 36). https://support.google.com/googleplay/android-developer/answer/11926878
- **Privacy:** privacy policy link in Play Console and inside the app. https://support.google.com/googleplay/android-developer/answer/10144311
- **Data safety form:** declare the data the ad SDK collects. https://developers.google.com/admob/android/privacy/play-data-disclosure
- **Ad verification:** put app-ads.txt on your website and link the site in the store listing. https://support.google.com/admob/answer/9363762
- **Europe:** releasing in the EEA, UK or Switzerland needs ad consent. https://support.google.com/admob/answer/7666519
- **Store listing:** app name, icon, screenshots, short description, content rating.

## 6. Order of work and open questions

1. Move the data to the new storage and test that nothing is lost.
2. Add first-launch setup, settings and the top bar.
3. Add token editing, the token PDF and the daily review PDF.
4. Add help, legal and support screens.
5. Build the app bundle (`flutter build appbundle`) and test on a real phone and printer.
6. Add AdMob with test ads.
7. Create the Play Console account and start the closed test.
8. Apply for public release, then switch on live ads.

Open questions:

- [ ] Is the app running as Flutter web now, or already on Android?
- [ ] Which printer is used: 58 mm, 80 mm thermal or A4?
- [ ] Which languages must appear on the token?
- [ ] Does the client accept ads, and who gets the income?
- [ ] What are the app name, support email and release date?

## 7. Privacy policy and terms of use (draft, needs a lawyer's check)

### Privacy policy

**App:** [App name]. **Developer:** Prakash Patil. **Effective date:** [release date].

- **Data you enter:** restaurant name, logo and token details are stored on your device. The developer does not receive them.
- **Advertising:** the app shows ads through Google AdMob. Google's ad software collects data such as IP address, device identifiers, app interactions and diagnostics. It uses this for advertising, analytics and fraud prevention. See https://policies.google.com/technologies/partner-sites
- **Sharing:** a PDF leaves your device only when you print, share or export it.
- **Deletion:** clearing the app's data or uninstalling it removes what the app stored. PDFs or backups you saved elsewhere remain.
- **Accounts:** the app does not ask you to create an account.
- **Changes:** updates to this policy are posted on this page with a new date.
- **Contact:** Prakash Patil, +91 88505 35237, [support email].

### Terms of use

1. You may use the app to create and manage tokens for your business.
2. Upload only names and logos that you have the right to use.
3. You are responsible for checking tokens, amounts and reports before relying on them.
4. Tokens and reports are not tax invoices.
5. Keep your own backups. The developer cannot recover data lost from your device.
6. The app is provided as it is, to the extent the law allows.
7. The app shows third-party ads. The developer does not endorse the advertised products.
8. These terms follow the laws of India.

## 8. User manual (check button names against the finished app)

### First-time setup
1. Open the app.
2. Enter your restaurant name.
3. Choose your logo and tap **Save**.

### Create and print a token
1. Tap **New token**.
2. Enter the details and tap **Save**.
3. Tap **Print** to send it to a printer, or **Share** to send the PDF.

### Edit a token
Open the token, tap **Edit**, change the details and save. The token number stays the same.

### Daily review
1. Open **Daily review** and pick a date.
2. Check the tokens and totals.
3. Tap **Export PDF** to save or share the report.

### Change the name or logo
Open **Settings**, make the change and save. New screens and PDFs use it.

### Back up your data
Open **Settings** and tap **Export data** regularly. Use **Import data** to restore it on a new phone.

### Common problems

| Problem | What to try |
| --- | --- |
| Printer not listed | Switch on the printer and check its Android print service |
| Logo looks unclear | Upload a larger, sharper image |
| Tokens are missing | Check the selected date, then restore your latest backup |
| No ads appear | Check the internet connection; ads are not always available |

### Contact developer support
**Prakash Patil**: call +91 88505 35237 or email [support email]. Say which phone you use and what happened.
