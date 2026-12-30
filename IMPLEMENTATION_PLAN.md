# Implementation plan — review required

Prepared: 12 December 2026. Status: core development authorized in conversation; external integrations deferred.

Development update: Prakash approved phase 1 token screens only, English, daily-reset numbering, Tap Tally / Tap. Bill. Done., and retaining Cash/UPI/Card recording plus inventory deductions. Ads, external account/setup work and publication stay on hold. An EZO printer is requested, but its exact model/paper width is still unconfirmed; the app asks for an explicit paper choice. Work is on `development/phase-one`; no commits, uploads or publication are authorized. The original questions below are retained as the planning record; answered decisions are superseded by this update.

The original planning review created only this file. Development now proceeds within the approved scope above. Approval to develop does not authorize deleting existing data, committing, pushing, uploading, publishing, or enabling live ads.

## 1. Sources reviewed and precedence

Read completely: `AGENTS.md` (including both repeated instruction blocks), `PROJECT_PLAN.md`, `DESIGN.md`, `README.md`, and `ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md`. These are the project Markdown files found outside generated/build/tool directories.

Reviewed the existing Flutter source in `lib/`, SQLite and backup/restore code, PDF service, widget test, dependencies, Android Gradle configuration, manifests, native launch resources, platform runners, and Git ignore rules. The application source was read during the preceding codebase review and checked again against the new requirements.

`design/reference.png` does not exist. Visually inspected the supplied root image, `Tap Tally Restaurant POS UI Showcase.png`, as the available reference. Do not move, rename, or extract assets from it during this planning phase.

Precedence: the user's explicit instructions control authorization and security; `PROJECT_PLAN.md` defines functionality; `DESIGN.md` defines appearance; `AGENTS.md` defines the development workflow. Where requirements conflict or affect existing data, resolve the questions below before the dependent implementation.

User-specific additions included here:

- Improve the splash experience.
- Food listings use icons only, including new items created by users. Do not add food photography, a food-photo upload field, or a remote image service.
- Produce a locally built APK after approved development, in addition to the locally built app bundle required by `AGENTS.md`.
- Wait for explicit plan approval before changing code.

## 2. What the app does now

### Application and data

- Flutter application named Gavthan Bar and Restro, with Material 3, blue/green styling, `StatefulWidget`/`setState` state handling, and direct screen navigation. Keep this architecture and extend the existing app.
- Current navigation: Home, Tables, History, Reports, Settings.
- Flow: table → customer → separate draft → add/change items → finalize → record Cash/UPI/Card → bill. Payment mode is a recorded label; there is no payment gateway or actual payment processing.
- Supports multiple customers per table, draft cancellation, category/product management, serving units, stock replenishment, low/out-of-stock indicators, date-based history, and date-range revenue totals by payment mode.
- Stores data in device-local SQLite through `sqflite`, not browser localStorage. Database: `gavthan_bar_restro.db`, schema version 2. Tables: `tables`, `customers`, `categories`, `products`, `orders`, `order_items`, `payments`, `stock_transactions`.
- No `dart:html` or `window.localStorage` usage was found in application code. `dart:io` is used for backup/restore and settings operations.
- Fresh databases seed eight tables and example bar/food products. Existing orders, customers, bills, product stock, and transaction history must survive the update.
- Drafts do not deduct inventory. Finalization performs status/payment/stock changes transactionally and blocks repeat finalization. Existing bills use timestamp/order-based identifiers, not the requested daily/continuous token sequence.
- Finalized bills cannot currently be edited. Product names/units are joined from current product records rather than stored as complete historical line snapshots.
- Backup copies the SQLite file after a checkpoint. Restore validates required table names and replaces the active file with rollback support. It does not package a restaurant logo/settings collection or implement browser data import.
- History deletion and draft cancellation already exist. No deletion will be executed during development. Their future availability and behavior require agreement; plan approval alone is not approval to erase records.

### Design and documents

- Existing splash loads the database, shows the Gavthan logo, waits briefly, then opens Home. A startup error is currently printed and navigation still continues; startup failure handling needs improvement.
- Existing product rows already use Material icons; there are no product photos or product icon-selection fields.
- Restaurant name/logo are hard-coded. There is no first-launch business setup or persistent business-branding service.
- A4 bill PDF, fixed-size narrow thermal PDF, preview, Android print-sheet integration, and PDF sharing exist. No watermark, token-edit metadata, daily-review PDF, or explicit user-selected PDF save flow exists. Printer integration uses the operating system print service, not direct Bluetooth/ESC-POS.
- Existing reports have totals and a date range, but no requested quick ranges, charts, or top-item aggregation.
- No AdMob, first-run logo selection, bundled Inter font, help manual, complete legal/contact screens, or fixed developer-credit footer exists.
- Only one widget test currently checks the Gavthan splash. No baseline test results are claimed in this planning review.

### Platform/build evidence

| Platform | Evidence and present limit |
| --- | --- |
| Android | Gradle project and an existing `build/app/outputs/flutter-apk/app-release.apk` are present. This is evidence of a previous artifact, not proof the current checkout builds successfully today. No fresh APK/AAB build was run for this review. |
| iOS/macOS | Standard runners exist. Builds are unverified and require a compatible macOS/Xcode environment. |
| Windows/Linux | Runners exist, but application startup does not configure SQLite FFI for desktop; FFI is only configured in the test. Desktop runtime support is unverified. |
| Web | Runner exists, but device SQLite/file operations have no web implementation. Do not claim the current app supports web. Obtain a separate legacy web export if that application exists. |

Installed CLI reports Flutter 3.41.6 and Dart 3.11.4, with a launcher warning (`The system cannot find the file specified.`) that needs baseline investigation after approval. Android configuration uses AGP 8.11.1, Kotlin 2.2.20, Gradle 8.14 and Java 17 compile compatibility. Installed Flutter defaults inspected locally specify compile/target API 36, but the final merged manifest must be checked. Current application ID is `com.example.gavthan_bar_restro`; release currently uses debug signing.

## 3. What needs to change

### Scope proposed for approval

Build phase 1 screens only: splash, first launch, Home, Tokens/new-edit token, token preview, Reports/daily review, and More/Settings/help. Proposed navigation: Home, Tokens, Reports, More. The new three-column Menu, Cart, and Tables redesigns are phase 2 and require explicit scope approval.

Existing table/customer/stock functionality and historical records must not be discarded or made inaccessible without agreement. The exact retained navigation and the relationship between existing bills and new tokens are blocking decisions, not assumptions. Basic item/category creation remains needed in phase 1 so users can enter their own food listings; that does not authorize the separate phase 2 Menu/Cart redesign.

### Appearance and splash

- Centralize colors, spacing, radii, typography, and component styles under `lib/theme/`; replace hard-coded screen colors as screens are updated.
- Follow the reference's dark headers, cream background, orange primary actions, white rounded cards, soft shadows, and simple bottom navigation. Use the orange wave on Home only.
- Bundle licensed Inter assets for offline use. Add an appropriate bundled fallback only if the approved languages require it.
- App icon, splash and About use the approved app brand. Tap Tally / Tap. Bill. Done. remains a proposal until confirmed. Business screens and documents show the saved restaurant identity.
- Coordinate Android's native launch screen with the Flutter splash to avoid a white flash. Show a small loader while initialization runs, then route to setup or Home. Avoid unnecessary delays and endless spinners; provide a safe retry/error state without resetting data.
- Use local Material/vector food/category icons with a stable default, optionally a small local icon chooser. New items immediately receive an icon, work offline, and remain recognizable after restart. No per-item network generation is needed or planned. Restaurant logo selection is separate and remains required.
- Use Indian currency grouping, calculated totals, minimum 48 dp action targets, readable contrast, status words plus colors, and responsive layouts at 360 dp with enlarged system text. Adjust small text on orange where necessary for readability.
- Do not copy reference sample figures, food photos, notification bell, Logout, payment-success wording, or GST amounts. Confirmation should say `Token saved` where appropriate.

### Functional additions

- Persistent first-launch restaurant name/logo setup, editable business settings, shared branding across headers and newly generated documents.
- Versioned, non-destructive storage extensions for branding, token numbering, token status, edit timestamps, immutable historical line details, and icon identifiers where needed. Final schema depends on the bill/token decision.
- Token creation and editing that retain the same token number and update totals safely. Number allocation must be transactional and unique under repeated taps/restarts; do not choose daily reset versus continuous without an answer.
- Printer-size-specific monochrome token PDF with logo, restaurant name, token number, date/time, items, totals, fixed `Built by Prakash Patil` footer, and a roughly 8% greyscale watermark. Print/share/save explicitly from a preview.
- Daily review by selected date, matching token totals and PDF output; Today/This week/This month, real charts and top items on Reports. Clarify week boundaries and how later edits affect previous-day reports.
- Export/import covering the database, business metadata, logo, and backup format version. Retain pre-migration data until verification and owner approval to remove it; import previews changes and requires approval before replacement.
- Manual, privacy policy, terms, contact and About/license screens under Settings. Keep `[App name]`, `[support email]`, `[release date]` placeholders until supplied. Legal drafts remain drafts pending owner/legal review.
- Test-only banner ads after the core app is validated, with consent-aware loading and offline failure handling. No ads on receipts/PDFs or beside Save, Print, Edit or other transactional controls.

## 4. Ordered development steps and tests

Do not execute these steps before explicit approval. Work on a new branch after approval; do not commit or push without separate authorization. After every development step run `flutter analyze` and `flutter test`, as required by `AGENTS.md`; report failures and resolve regressions before advancing. Use synthetic fixtures, never live business records, for destructive/failure tests.

| Step | Work and dependencies | How it will be tested / completion evidence |
| --- | --- | --- |
| 0. Resolve scope and establish baseline | Obtain answers to blocking questions below; create an isolated development branch without altering supplied files. Check root and nested ignore rules before any commit, then extend protection for secrets and local business files. Check SDK warning, dependencies/licenses/maintenance and existing tests; run an Android baseline build after approval. | Record baseline analyze/test/build results and existing failures. Use `git check-ignore` on harmless candidate paths; check tracked/staged file names for secrets without printing their contents. Confirm no live database is opened by tests and no files are uploaded. |
| 1. Preserve and extend storage | Follow PROJECT_PLAN step 1, adapting to the actual SQLite v2 database. Build additive/versioned migrations, settings/logo storage, token schema and safe export/import. Preserve legacy records and IDs. Decide how old bills appear before implementing mapping. Keep old database/backup intact until verified. Web import is conditional on a real source/export format. | Test synthetic v1/v2 → new-schema upgrades and fresh installs, row/ID/totals/stock equivalence, legacy drafts/history access, repeated migration, invalid/newer/corrupt backups, interrupted restore, logo/settings round-trip and rollback. Compare logical data before/after; confirm imports do not silently replace existing data. |
| 2. Theme, branding, onboarding and splash | Follow PROJECT_PLAN step 2. Add shared theme/components and business identity reading; improve native/Flutter splash, first-launch setup and editable settings. Persist copied/resized logo in app-private storage. Apply approved branding to Home and retained access paths. | Widget-test first run versus completed setup, canceled/invalid logo selection, missing logo, process restart, settings propagation, startup failure/retry, and no repeated setup after successful save. Manually check cold/warm launch, no white flash, keyboard/insets, 360 dp, large text, and airplane mode. |
| 3. Token flow and icon-only items | Start PROJECT_PLAN step 3. Reuse services and existing state handling; add agreed Tokens navigation, item/category maintenance, local icons, creation/editing, unique numbering and edit metadata. Enforce agreed inventory/payment semantics without modifying historical bill numbers. | Test create/edit/reopen, unchanged token number, daily rollover or continuous sequence as selected, rapid Save taps, transaction failure, empty/invalid items, decimal totals, stock adjustments on edits if applicable, and historical price/name preservation. New food listing must show an icon without any photo field or network request. |
| 4. Token PDF, daily review and reports | Complete PROJECT_PLAN step 3. Implement chosen paper size/languages, watermark/footer, explicit save/print/share and accurate selected-date review. Add chart/quick ranges/top items from stored data. | Check PDF bytes/page dimensions, long item lists/pagination, watermark readability, footer, rupee and all approved scripts. Cross-check screen/PDF totals against independent fixture totals; test midnight/month boundaries, week definition and edit-date behavior. Test picker/share cancellation and unavailable printer. Confirm no ad appears on documents. |
| 5. Help, legal and support | Follow PROJECT_PLAN step 4. Add offline manual, draft legal pages, support details and licenses; verify manual button labels match actual UI. Use an external dialer link rather than placing calls directly. | Open every screen offline, check links and placeholders, verify contact action handles a missing dialer safely, and ensure manual instructions match the app. Owner confirms support details/legal text before release. |
| 6. Pre-ad Android acceptance build | Follow PROJECT_PLAN step 5. Locally build an APK for installation and an AAB for the release requirement. Confirm application identity/signing approach before creating an upgrade artifact. Validate effective target API at least 36 and merged permissions. | Run release builds and inspect artifact metadata/signing/manifest. With developer-provided access, test installation/update over the existing app without uninstalling or clearing data, restart, offline use, a real phone and actual printer. Record device/printer and unresolved issues; do not claim hardware tests without evidence. |
| 7. Test ads and privacy integration | Follow PROJECT_PLAN step 6 only after ad acceptance/ownership/regions are confirmed. Add maintained `google_mobile_ads`, public Google test IDs, centralized configuration and required consent/privacy options. Reserve a clearly separated banner region away from transactional buttons. | Test recognized test-banner display on Android, no-fill/network failure, denied/required consent, privacy options, and airplane mode. Confirm ads never block setup, token saving, PDFs or printing; inspect SDK-added permissions and outgoing data behavior; no restaurant/token data is supplied to ad requests. |
| 8. Final regression and local APK/AAB handoff | Rebuild after ads so delivered artifacts include the tested final changes. Re-run data-preservation, branding, editing, reporting, accessibility and offline acceptance checks. Update documentation only within the approved development scope. | `flutter analyze`, `flutter test`, `flutter build apk --release`, `flutter build appbundle --release`; inspect target/signature/test-ad configuration again. Deliver local artifact paths, versions, checksums and test results. Expected paths: `build/app/outputs/flutter-apk/app-release.apk` and `build/app/outputs/bundle/release/app-release.aab`. |

PROJECT_PLAN steps 7–8 (Play Console closed testing/public release) are developer-managed future activities, outside authorized execution. Do not create accounts, upload a build, deploy a privacy-policy site/app-ads.txt, invite testers, apply for release, or switch to live ads. Prepare guidance only when requested. A successful local APK build does not mean Play Store approval.

## 5. Security and credential handling

### Secrets and signing

- Never put passwords, API keys, tokens, private/signing keys, or credential values in source, Markdown, logs, tests, or chat.
- Current root `.gitignore` covers generated/editor directories but not root secret files. `android/.gitignore` ignores `key.properties`, `.jks`, `.keystore` within its scope; candidate root `key.properties`, `release.jks`, `.env`, `.env.local`, and a local backup path were not ignored in the review. No matching tracked signing/environment secret file names were found; that is not a complete secret scan.
- First approved development step must cover secrets anywhere in the repository, including `.env` variants, keystores, signing properties, service credentials, plus local databases/backups/logos when they contain business data. Validate ignore behavior and tracked/staged contents before the first commit. Do not modify ignore files during this planning-only phase.
- Ask for the existing signing/app identity situation before changing signing or application ID. An upgrade requires the matching application ID and signing identity; changing these can strand existing data or prevent installation as an update. Never uninstall the existing app as a workaround without explicit approval.
- If signing credentials are required, explain how the developer enters them locally in ignored `android/key.properties` or a secure local environment/credential store, with the keystore outside the repository. Never ask for values in chat or print the file. Use no real credentials for planning or test ads.
- AdMob identifiers are public configuration identifiers, not secret authentication tokens. Use only Google's public test IDs during development, as documented in `AGENTS.md`; do not reproduce or request real IDs in this plan. Later release configuration must be centralized and entered locally by the developer. No live ads without a separate approved release action.

### Permissions and privacy

- Keep the Android permission set minimal and inspect the merged release manifest, including permissions added by dependencies. Release currently has no explicitly declared uses-permission in its main source manifest; debug/profile declare Internet for development.
- Use system photo/document pickers for restaurant logos and PDF/backup destinations. Do not request broad storage/media access, camera, microphone, contacts, location, phone-call permission, or Bluetooth merely for anticipated features. External dialer launching does not require direct call permission. Direct printer transport would need a separately agreed requirement.
- Add Internet/network-related permissions only as necessary for the approved ads SDK; evaluate advertising-ID declarations and backup rules deliberately. Core POS/token functions must remain offline.
- Keep database, copied logos and settings in app-private storage. SQLite here is not encrypted at rest; do not claim otherwise. Agree on backup sensitivity/encryption needs before adding a key-management scheme. Explicitly decide Android automatic cloud backup/device transfer behavior, since app-private storage alone does not establish a no-cloud-backup policy.
- Validate imported schema/version, file sizes and formats, IDs, references and numeric values before use. Stage imports and retain rollback data. Keep migrations non-destructive; no silent reset on database errors.
- Export/share only after an intentional user action to a chosen destination. Clearly explain that exported backups/PDFs can contain business or customer data. Temporary export files must have controlled retention; do not remove the only preserved old-data copy.
- No customer names, orders, revenue, business details, logo contents, full database paths containing personal information, or credential values in logs/crash messages. Replace raw startup exception logging with sanitized diagnostics during approved development. Do not add business analytics or remote data upload.
- Before any ad request, honor consent eligibility/privacy choices. Review SDK disclosures, region/audience settings and privacy policy consistency before release. App data must not be passed to ads.

## 6. Risks and conflicts requiring resolution

| Finding | Proposed handling / decision needed |
| --- | --- |
| PROJECT_PLAN assumes localStorage; actual application already uses SQLite v2. | Extend SQLite safely; do not migrate a nonexistent web store or rebuild storage. Ask whether another web version has data to import. |
| Existing app is a bill/payment-mode/inventory POS; new requirements describe editable tokens and no actual payments. | Agree token meaning and reporting/stock semantics. Preserve existing bills, drafts and payment-mode history. Do not relabel paid sales as unpaid tokens silently. |
| DESIGN phase 1 omits Tables, while the current order flow requires them. | Confirm token-only navigation versus retained table/customer entry points. Preserve old functionality/data until this is decided. Phase 2 redesign remains deferred. |
| DESIGN calls the app Tap Tally (proposed); AGENTS forbids inventing the app name. | Keep `[App name]` in unresolved new copy; confirm Tap Tally before replacing installed branding. Existing Gavthan records remain intact. |
| `design/reference.png` is absent; the supplied PNG is at the project root. | Use the inspected showcase for planning only; ask whether it is the intended reference. Do not fabricate a missing image. |
| DESIGN allows optional food photos; user explicitly prohibits them. | User instruction wins: icons only for food, with an immediate local default for each new listing. Restaurant logo upload remains separate. |
| Reference shows GST, payment success, photos, Logout and notifications. | Follow functional/design text instead: no copied tax/payment claims, photos, accounts or notification affordances. GST requires a separate decision and terms review. |
| AGENTS repeats its instructions and refers to token numbering as a question; PROJECT_PLAN does not define numbering. | Treat both AGENTS blocks as cumulative, compatible instructions; explicitly resolve numbering before schema/PDF work. |
| Existing deletion/restore paths can erase records; user prohibits unapproved loss. | Never exercise them on live data. Agree whether UI should retain, restrict or archive destructive operations; preserve a verified original for migrations/imports. |
| Bill names/units come from mutable product rows; edits could change historical documents. | Preserve original history and introduce agreed snapshot/edit rules. Do not invent historical values that were never stored. |
| Thermal PDF is fixed-height; script support and physical printer are unknown. | Choose paper width/languages first; handle long receipts and font shaping, then test on hardware. A bitmap PDF fallback may help scripts but needs print-quality testing. |
| Current branding/seed products are client-specific. | Keep installed users' data. Ask whether new generic installs should start empty, with examples, or with a separate optional sample mode. |
| Existing debug release signing and example application ID. | Establish upgrade and release identity before changing either. APK for testing and store-ready signed artifacts have different readiness requirements. |
| Store/ads rules and package support change over time. | Verify at implementation/release gates. Hardware tests, consent configuration and owner/legal decisions cannot be inferred from source code. |

## 7. Questions for Prakash

### Required before the dependent development

1. **Scope:** Is phase 1 token-focused only, or do you also want phase 2 Menu/Cart/Tables redesign now? Should existing table/customer orders remain available in this release, and from which navigation entry?
2. **Meaning of a token:** Is it a kitchen/order token, a finalized sale/bill, or both? Should Cash/UPI/Card recording and stock deductions stay? How should editing an already finalized record adjust inventory and revenue? What should the app do with existing bills and active drafts?
3. **Printer:** 58 mm thermal, 80 mm thermal, or A4? Which exact printer/model and Android print service are used? Is the existing system print dialog acceptable?
4. **Languages:** Which languages must appear in the UI and on tokens/PDFs: English, Marathi, Hindi, or a combination?
5. **Numbering:** Daily reset or continuous? What format/start number is required, and how are duplicates prevented across imported/restored data? Editing must always preserve a token's number.
6. **Existing installs/data:** Is the client currently using Android, a separate Flutter web version, or both? Is there real data to preserve, and an export format from another version? Are there multiple devices whose backups must merge?
7. **Identity:** Confirm the app name (is Tap Tally approved?), tagline/logo source, and Android application ID. Is this an upgrade to an existing installed/published app or a new general app? Do you have the existing signing identity available locally? Do not share keys/passwords in chat.

### Decisions needed before the relevant feature/release

8. **Ads:** Does the client accept banners; who owns the app and receives revenue? Which countries and age audience are intended? Should the first APK be ad-free for review or include test banners after core validation?
9. **Support/legal:** What are `[support email]` and `[release date]`? Confirm the contact phone already provided in PROJECT_PLAN. Who approves the privacy policy/terms and supplies the public privacy-policy/site URL when needed?
10. **Tax:** No GST by default in the proposed scope. Is GST actually required? If so, confirm registration details/rules/rates and document type before implementation; do not paste sensitive credentials.
11. **Reports:** Does an edit change the original token day's totals or the edit day's totals? What starts the week? Should historical PDFs keep original restaurant branding, or use current branding when regenerated?
12. **Data controls:** Should delete-history/cancel/replace-import actions remain available, be restricted, or use archiving? Is merge import required? Should exported backups be encrypted, and should Android cloud backup/device transfer be allowed?
13. **New installs:** Start with an empty food catalog, optional sample data, or the current bar catalog? For icons, is automatic category/default assignment enough, or should users choose from a small offline icon set?
14. **Delivery:** Is a local review APK sufficient first, with a production-signed APK/AAB later? Who will perform the real phone/printer checks? No artifact will be uploaded or published by the agent.
15. **Reference:** Confirm that `Tap Tally Restaurant POS UI Showcase.png` is the intended replacement for the missing `design/reference.png`.

Unanswered printer, language, numbering, data/scope and app-identity questions remain explicit blockers for their dependent work; plan approval must not be interpreted as an answer to them.

## 8. External requirements checked for planning

Checked official sources on 12 December 2026; recheck before release:

- New phone/tablet app submissions and updates currently require target API 36 or higher: [Google Play target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878).
- Personal developer accounts created after 13 November 2023 have a production-access testing requirement of at least 12 opted-in testers continuously for 14 days: [Google Play account testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465). Confirm account type/date; this is not a promise of approval.
- The Flutter ads plugin requires platform configuration and supports Android/iOS, not desktop/web: [Google Mobile Ads Flutter setup](https://developers.google.com/admob/flutter/quick-start).
- Check consent status, show required consent forms/privacy options, and gate ad requests on eligibility: [Google UMP Flutter guidance](https://developers.google.com/admob/flutter/privacy).

No new packages are selected or installed in this planning phase. Check maintenance, licenses, SDK compatibility and whether an existing dependency suffices before adding any. Prefer existing `file_picker`/`printing` flows where suitable; consider settings/path/image/ads/link packages only for approved needs.

## 9. Review gate and eventual acceptance

The original planning-only gate was followed by explicit development/scope approvals in conversation. The deliverable is now the approved phase 1 implementation and local review builds. Ads/external setup and production publication remain deferred. Unanswered support email/release date and printer hardware details remain release/physical-verification requirements, not fabricated values.

After approved implementation, acceptance requires preserved existing data; restart-safe business setup; the approved splash/design; icon-only user-created food items; token create/edit with stable numbers; matching on-screen/PDF daily totals; chosen-language and real-printer verification; complete backup/import; offline operation and help; safe test ads if approved; clean required checks; and locally built APK/AAB with documented signing/API status. Nothing is published, uploaded, pushed, or erased as part of acceptance without separate approval.

## 10. Implementation verification record

The approved phase 1 core has been implemented on `development/phase-one`: Tap Tally splash/theme/app icon, first-launch business setup, editable name/logo branding, Home/Tokens/Reports/More, icon-only item listings, daily token numbering, draft/finalized token edits, payment-mode recording, inventory adjustments, PDF preview/save/print/share, date-range reports/charts/top items, complete SQLite backup/restore, offline manual/legal/contact/About and licences. Legacy table/customer workflows remain available under More.

SQLite v4 is additive. Version 1/2/3 migration tests preserve available legacy data and retain pre-upgrade files. Business logo bytes are stored in the database rather than as a separate path, making the existing database export self-contained. Restore checks schema/version/integrity, retains the prior database and rejects invalid/future files. Previous token contents are retained locally for recovery. Legacy-screen changes also invalidate stale token editors.

Software verification:

- `flutter analyze --no-pub`: no issues found.
- `flutter test --no-pub`: all 17 tests passed, including migration/backup safety, stock and revenue updates, stale/repeated saves, snapshot preservation, date boundaries, receipt dimensions/pagination, branding after restart and the phone-width screen flow.
- Setup is additionally checked at 360 dp with enlarged text. Synthetic-data screenshots are in `build/verification/`.
- Rendered and inspected generated receipts. Short 58 mm receipts fit their content (sample approximately 105 mm tall); the logo is greyscale, the watermark uses 8% opacity behind content, and the exact footer appears. Long receipts paginate and retain their selected widths.
- APK release build succeeded after a Windows R8 file lock was cleared by stopping Gradle daemons and using one worker/no persistent daemon. The final APK is version 1.1.0 (code 2), application ID `com.example.gavthan_bar_restro`, minimum API 24, target/compile API 36, and label Tap Tally.
- APK signature verification passed and its public signing-certificate fingerprint matches the previous supplied APK. Existing debug signing remains in use; this is a review artifact, not production-signing approval.
- `flutter build appbundle --release --no-pub` also succeeded (approximately 49.1 MB); JAR verification completed with the expected self-signed review-certificate warnings. Named local copies are `build/deliverables/TapTally-1.1.0-review.apk` and `build/deliverables/TapTally-1.1.0-review.aab`. The APK is approximately 61.4 MB. Neither artifact was uploaded.
- The merged release manifest has no broad storage, media, camera, contacts, location, Bluetooth, call or Internet permission. The only uses-permission is AndroidX's app-scoped signature permission for non-exported receivers. Automatic Android cloud backup/device transfer are disabled.
- Git ignore checks cover environment/signing files and local databases/backups; no matching signing/environment secret files were tracked. No application console logging of business/personal data was introduced. No data was uploaded, published, pushed, committed or deleted from a real client database.

Still external/deferred: AdMob and account/consent/store setup; production identity/signing review; public legal approval and `[support email]` / `[release date]`; real Android installation/update testing and the exact EZO model/paper width/print-service compatibility. No Android device was connected for hardware tests. Direct Bluetooth/ESC-POS support is not claimed. These limitations remain explicit even though the core implementation/software checks are complete.

## 11. Windows request and delivery

After the Android handoff, Prakash requested a Windows EXE for laptop testing. That request is implemented without changing the delivered APK. Existing locked FFI/path-provider dependencies were promoted for desktop runtime use, Windows startup now initializes SQLite in persistent app data, desktop PDF saving writes the selected file, and Windows backup uses a local save dialog. Desktop branding/version resources identify Tap Tally 1.1.0+2. No schema reset or client-data migration was needed for this additional build.

`flutter build windows --release --no-pub` succeeded. Analysis is clean and all 20 tests passed; the three additional tests cover desktop database persistence, actual PDF file writing and cancel behavior. Delivery is `build/deliverables/TapTally-Windows-1.1.0-review.zip`, containing `TapTally.exe`, runtime DLLs, Flutter assets, and licence notices. The archive was checked for required files, CRC integrity, portable SQLite resolution and absence of business databases/secret files.

The actual portable executable was launched with a separate synthetic-data profile. Its window was created and SQLite, Flutter, PDFium and printing DLLs were loaded from the delivery folder. Full GUI automation could not run: the computer-use native pipe was unavailable, including after recovery attempts. Manual GUI/printing review remains pending on the user's laptop. The sample profile was kept outside the package; the test process was stopped. The archive contains no sample/client database. Ads, external setup, signing and publication remain deferred.

## 12. Splash and navigation follow-up

Prakash requested a visible startup splash and removal of the current menu and tables. He clarified **Hide the menu/table screens only**. The More links to Menu/Items & Stock, Existing tables & customers and Table Setup have therefore been removed. Their source code, SQLite tables, sample seeding on fresh installs and all saved data remain intact. Selecting an existing table when creating a token is retained; no table-free ordering redesign was requested.

The startup splash now animates in over 550 ms and remains visible for at least 1.4 seconds while database/profile preparation runs in parallel. Preparation failures retain the Retry screen without resetting data. Opening a logo picker or returning to an active app does not restart the splash or discard the user's current screen.

To keep the earlier approved user-created food-listing requirement usable with the management screen hidden, the token editor now opens the existing item form from **Add food listing**. It defaults to the Plate unit, uses icons and accepts opening stock. Refreshing the catalog after creation preserves the token's unsaved lines, quantities and payment selection. Menu/table management, including editing stock through those screens, is intentionally inaccessible under this navigation choice.

Review version is increased to **1.1.1+3**. Analysis is clean and all 20 automated tests pass, including the minimum splash duration, creating a listing from a phone-width token editor without losing unsaved quantities, saving that token, and the absence of the removed navigation links. No database migration, permissions, dependencies, credentials or external integration changes were needed. The 1.1.0 deliveries are preserved separately.

Updated local builds succeeded: `flutter build apk --release --no-pub`, `flutter build appbundle --release --no-pub` and `flutter build windows --release --no-pub`. Deliveries:

- `build/deliverables/TapTally-1.1.1-review.apk` (63,837,688 bytes).
- `build/deliverables/TapTally-1.1.1-review.aab` (51,248,366 bytes).
- `build/deliverables/TapTally-Windows-1.1.1-review.zip` (18,628,225 bytes). Extract the entire archive before opening `TapTally.exe`.

The APK reports version code 3, version name 1.1.1, minimum API 24, target/compile API 36 and the retained application ID. Its verified signing certificate matches the earlier review APK. AAB JAR verification reports a verified archive with expected self-signed review-certificate warnings; production signing is still deferred. All three archives passed CRC checks. The Windows ZIP includes the runtime dependencies/licence notices, has portable SQLite mapping and contains no database or secret files. Its executable was launched hidden with a separate temporary profile and loaded Flutter, SQLite, PDFium and printing DLLs from the package folder; the test process was then stopped. Full native GUI and real phone/printer testing remain pending. Artifact sizes/hashes are in `build/verification/artifacts-1.1.1.json`, and the Windows process smoke result is in `build/verification/windows-smoke-1.1.1.json`. Nothing was committed, pushed, published or uploaded.
