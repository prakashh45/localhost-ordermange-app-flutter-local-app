# Tap Tally

Offline Flutter restaurant tokens, billing, inventory and daily reviews. Phase 1 updates the existing Gavthan application; its package/application ID and legacy records are retained. App version: `1.1.1+3`.

## Phase 1

- Dark/orange animated splash on app startup, visible for at least 1.4 seconds while saved data loads, and cream/orange theme with bundled Inter fonts.
- First launch requires the restaurant name and logo. More → Business details updates branding on screen and in newly generated documents.
- Home, Tokens, Reports and More navigation. Menu, table/customer management and Table Setup screens are hidden from navigation at the user's request. Their code and saved data are retained.
- New tokens select an existing table, optionally name the customer, and use an offline item list with icons. Food photographs and food-photo uploads are not included.
- Add food listing inside the token editor creates an item with opening stock without discarding unsaved token edits. Fresh installs have no preloaded dishes. Stock and table management screens are hidden; selecting an existing table for a token remains available.
- Daily numbers such as `TT-20261212-001`; canceled numbers remain reserved. Editing does not change the identifier.
- Save draft does not deduct stock. Save token records Cash/UPI/Card and deducts stock. Editing a saved token adjusts stock by the quantity difference and updates the original sale day's totals. Payment processing is not integrated.
- Product names, units and prices are preserved for token history. Previous token contents are retained in local edit records, and stale editors cannot silently overwrite a newer save.
- Token PDF preview, print, share and explicit save to device. Select the actual 58 mm, 80 mm or A4 paper size in the preview or More → Printer settings. Documents use a greyscale logo/watermark and the fixed footer `Built by Prakash Patil`.
- Short thermal receipts fit their content; longer receipts paginate. No fixed full-length sheet is used for a short thermal token.
- Reports support selected dates, Today, This week (Monday onward), This month, daily charts, payment-mode totals, top items and PDF export. Drafts are excluded from sales.
- Offline manual, draft privacy policy/terms, developer contact, About and open-source licences.

## Storage and safety

The existing `gavthan_bar_restro.db` remains the local database. SQLite schema version 4 adds the business profile, token metadata, historical line snapshots, token edit records and printer preferences. Restaurant logos are resized and stored inside the database, so the database export contains the logo as well as restaurant records.

Migration is additive. Before upgrading an existing schema, the app checkpoints and retains a copy named like `gavthan_bar_restro.db.pre_v2_...`. Restore validates integrity, version and required schema, asks for confirmation in the UI, and keeps the previous database in a unique recovery copy. Recovery copies are not automatically deleted. Export does not overwrite existing files.

Android automatic cloud backup and device transfer are disabled. Use the app's explicit database export/import for transfers. Exported backups and PDFs can contain business/customer information; store and share them deliberately. SQLite is app-private but is not encrypted by this implementation. No app/business data is sent to a server or written to application logs.

Fresh installs start with no dishes, 8 tables and generic categories (Food, Snacks, Beverages, Desserts, Bar, Other). Existing user products, customers, drafts, finalized bills and stock are not reset. A separate legacy web/localStorage importer needs an actual export format; no browser storage was found in this repository.

## Android development and builds

Use a current compatible stable Flutter SDK (verified with Flutter 3.41.6 / Dart 3.11.4), Android SDK/API 36 and the configured Java/Gradle toolchain.

```powershell
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release
```

Standard outputs:

- APK: `build/app/outputs/flutter-apk/app-release.apk`
- AAB: `build/app/outputs/bundle/release/app-release.aab`
- Named delivery copies: `build/deliverables/TapTally-1.1.1-review.apk` and `build/deliverables/TapTally-1.1.1-review.aab`
- Synthetic-data screen captures and sample PDFs: `build/verification/`
- Copies of earlier release APKs: `build/previous-release/`

The existing release build configuration uses the Android debug signing identity. These are local review builds, not production signing/release approval. A compatible update to an installed app requires its original application ID and signing identity. Do not uninstall or clear an installed client's app to bypass a signing mismatch.

On this workstation the Flutter batch launcher and cached engine stamps disagreed. Verification/build commands used the process-local `FLUTTER_PREBUILT_ENGINE_VERSION` value corresponding to the installed Flutter 3.41.6 engine content hash (`5cdd32777948fa7a648fac915f8da7120ac7e97a`). The intact same-version Dart SDK cache was copied back without deleting its backup. This is a workstation SDK workaround; no project dependency or global environment setting was changed for it.

A subsequent Windows lock on generated R8 output was resolved by stopping Gradle daemons and using process-local `GRADLE_OPTS=-Dorg.gradle.daemon=false -Dorg.gradle.workers.max=1`. Project signing/build configuration was not changed for that workaround.

## Printer and release boundaries

EZO is the requested printer brand; the exact model and paper width have not been supplied. Paper selection is explicit, and printing uses Android's system print dialog. Direct Bluetooth/ESC-POS integration is not included. A real phone and printer test is still required; a generated PDF or successful APK build does not establish physical printer compatibility.

Ads, consent/account setup, Play Console work and publication remain deferred by request. No ads SDK or live ad IDs have been added. No build is uploaded, published or pushed.

Before public release, supply/approve `[support email]` and `[release date]`, review the legal drafts, confirm the production application identity/signing configuration, and complete real-device/printer testing. Do not put passwords, API keys, tokens or private signing material in source, Markdown or chat; enter future credentials only in ignored local configuration or a secure credential store.

Android and Windows release builds have been verified. iOS/macOS/Linux builds and web storage support remain unverified.

Inter's licence is bundled at `assets/fonts/OFL.txt` and registered in the app's licence list. No new third-party package was added for this phase.

## Windows laptop review build

The subsequent Windows request is implemented. The existing locked `sqflite_common_ffi` and `path_provider` packages are runtime dependencies; their versions were not upgraded. Windows startup initializes SQLite FFI and uses persistent per-user application data outside the extracted program folder. Android and Windows keep separate local databases and do not sync automatically.

Build with `flutter build windows --release`. The executable is `build/windows/x64/runner/Release/TapTally.exe`. Distribute its complete folder, including DLLs and `data/`, rather than the EXE alone.

The portable review package is `build/deliverables/TapTally-Windows-1.1.1-review.zip`. Extract everything, then run `TapTally.exe`. Microsoft C++ runtime DLLs and the SQLite/printing dependencies are included. The archive contains no business database, credentials or synthetic test records. Third-party licence notices are included. Previous review builds remain available separately.

Windows PDF export explicitly writes the selected destination file, and backup uses a local save dialog. Normal startup stores its database under the application's Windows user-data directory. A desktop-only `--data-directory=<absolute-path>` argument supports isolated test profiles.

Verification: analysis clean; all 20 automated tests passed; Windows release build succeeded; portable ZIP contents/CRC/native-asset mapping checked. The delivered EXE launched from the package folder and loaded SQLite, Flutter and PDF printing DLLs from that folder. Full native GUI workflow verification was unavailable because the computer-use helper could not connect; manual laptop/physical-printer testing remains pending. No installer, certificate signing, publication or upload was performed.
