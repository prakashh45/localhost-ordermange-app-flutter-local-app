# Instructions for the coding agent

You are updating an existing Flutter restaurant token app for release on Google Play. Read `PROJECT_PLAN.md` first. It holds the requirements.

## Before changing code

1. Read `pubspec.yaml`, `lib/`, `android/` and all storage code.
2. Report what you found: how data is stored, which platforms build today, and any use of `dart:html` or `window.localStorage`.
3. Ask the developer the open questions in section 6 of the plan. Do not guess the paper size, languages or token numbering (daily reset or continuous).
4. Propose your task list and wait for approval.

## Rules

- Change the existing app. Do not rewrite it or replace its state management.
- Work on a new git branch, one step at a time, in the order in section 6.
- Never delete or overwrite existing user data. Keep the old data until migration is verified.
- A token keeps its number when edited.
- Use open-source packages. The exception is Google's ad SDK through `google_mobile_ads`. Check each package is maintained before adding it.
- Never place ads on the token, on any PDF, or next to Save, Print or Edit buttons.
- Footer text is exactly: `Built by Prakash Patil`. It is not editable in the app.
- Do not invent the app name, support email or release date. Leave the bracketed placeholders and list them.
- Do not commit keystores, passwords or `key.properties`.
- Do not publish or upload anything to Play Console. The developer does that.

## Ads during development

Use Google's test IDs only:

- Android app ID: `ca-app-pub-3940256099942544~3347511713`
- Banner unit ID: `ca-app-pub-3940256099942544/6300978111`

Keep live IDs in one configuration file. The developer adds them before release.

## Checks after each step

Run `flutter analyze` and `flutter test`. Before release, run `flutter build appbundle` and confirm the target SDK is at least 36.

## Done means

- [ ] First launch asks for name and logo, and both survive an app restart.
- [ ] Changing them in Settings updates the top bar and new PDFs.
- [ ] A token can be created, edited, printed and shared.
- [ ] The daily review PDF matches the tokens and totals for the chosen date.
- [ ] Existing data is migrated with no loss, and export and import work.
- [ ] User manual, privacy policy, terms, contact and About screens open.
- [ ] A test banner appears, and the app works offline without it.
- [ ] Tested on a real Android phone and the real printer (developer to confirm).


# Instructions for the coding agent

You are updating an existing Flutter restaurant token app for release on Google Play. Read `PROJECT_PLAN.md` first. It holds the requirements. Then read `DESIGN.md` and look at `design/reference.png` before building any screen. Build phase 1 screens only, unless the developer asks for phase 2.

## Before changing code

1. Read `pubspec.yaml`, `lib/`, `android/` and all storage code.
2. Report what you found: how data is stored, which platforms build today, and any use of `dart:html` or `window.localStorage`.
3. Ask the developer the open questions in section 6 of the plan. Do not guess the paper size, languages or token numbering (daily reset or continuous).
4. Propose your task list and wait for approval.

## Rules

- Change the existing app. Do not rewrite it or replace its state management.
- Work on a new git branch, one step at a time, in the order in section 6.
- Never delete or overwrite existing user data. Keep the old data until migration is verified.
- A token keeps its number when edited.
- Use open-source packages. The exception is Google's ad SDK through `google_mobile_ads`. Check each package is maintained before adding it.
- Never place ads on the token, on any PDF, or next to Save, Print or Edit buttons.
- Footer text is exactly: `Built by Prakash Patil`. It is not editable in the app.
- Do not invent the app name, support email or release date. Leave the bracketed placeholders and list them.
- Do not commit keystores, passwords or `key.properties`.
- Do not publish or upload anything to Play Console. The developer does that.

## Ads during development

Use Google's test IDs only:

- Android app ID: `ca-app-pub-3940256099942544~3347511713`
- Banner unit ID: `ca-app-pub-3940256099942544/6300978111`

Keep live IDs in one configuration file. The developer adds them before release.

## Checks after each step

Run `flutter analyze` and `flutter test`. Before release, run `flutter build appbundle` and confirm the target SDK is at least 36.

## Done means

- [ ] First launch asks for name and logo, and both survive an app restart.
- [ ] Changing them in Settings updates the top bar and new PDFs.
- [ ] A token can be created, edited, printed and shared.
- [ ] The daily review PDF matches the tokens and totals for the chosen date.
- [ ] Existing data is migrated with no loss, and export and import work.
- [ ] User manual, privacy policy, terms, contact and About screens open.
- [ ] A test banner appears, and the app works offline without it.
- [ ] Tested on a real Android phone and the real printer (developer to confirm).