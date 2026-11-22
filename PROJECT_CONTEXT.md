# WasteWise development handover

Updated 22 November 2026. Owner: S.T. Kavindu Prabashwara, 2022ICTS28. TICT3153 ICT Expo 5.0.
Authoritative folder: D:\NebulaBloom\wastewise. Read AGENTS.md and README.md before edits.
Flutter 3.41.7 / Dart 3.11.5; English UI, forest green/mint Material 3 theme.

## User objective and scope

Complete the functional proposal app, incrementally and with regular verified GitHub commits. The user wants the native Android app on the phone, not a browser substitute. Keep the workflow easy to explain and use.

Proposal: Android app and responsive Flutter web dashboard; resident requests sorted plastic/paper/cardboard with optional photo, saved address/location and preferred date; coordinator plans area trips/date/collector; collector marks collected or missed; missed pickups can be rescheduled; centre staff or coordinator records actual material weights and a receipt; reports and traceable history.

One operator/centre and a sample service area for an academic project. No collection partnership is claimed. No payments, live GPS, route optimisation, AI or sensors. A preferred date is never a confirmed booking.

## Final agreed account flow

Public signup is **Resident-only**. Coordinator-only **Team → Add Staff** creates Collector or Centre Auth accounts with preassigned profiles. It uses a secondary Auth instance so the coordinator stays signed in. Passwords are shown once and never saved in Firestore. All roles use the same login; staff may use email password reset. Existing Team role changes are for trusted corrections.

No invitation codes and no public staff-role selection. Earlier ideas were rejected because residents could claim staff access. Do not restore those approaches.

Owner coordinator email: nebulabloom2k25@gmail.com. The user created the account/profile in the native app. tools/set_coordinator.cjs successfully granted coordinator access. Never request passwords in chat.

## Current implementation

- Firebase Auth email/password, registration/login/logout/reset and session restoration.
- Stable root MaterialApp and keyed nested Navigators across auth/role changes. Replacing MaterialApp across auth caused detached-focus errors; preserve the stable structure and dispose old account routes.
- Firestore profiles, request streams, trips, assignments, missed/reschedule, collected status, measured receipt, immutable history and reports/monthly CSV summaries.
- Staff selection lookups use Source.server, avoiding incomplete first cache snapshots.
- Optional gallery photo up to 200 KB stored inline in Firestore; Cloud Storage from the preliminary plan is not used.
- Deny-by-default rules enforce roles/ownership, atomic events/receipt and one-time valid weights. Rules deployed to the actual project.
- Animated Welcome before login, Get started opens login or existing session dashboard, Settings Dark mode saved on device, theme-aware screens/profile settings.
- Guest practice remains explicit and session-only.

## Project and tooling

Firebase project wastewise-3607f, number 824913951773; default Standard Firestore asia-south1. Web app 1:824913951773:web:cbf709ae5e26562001daf4. Android app 1:824913951773:android:7e83dbd493f1da8501daf4, package lk.wastewise.wastewise. Config files are generated and committed; no administrator keys are in the app.

Private GitHub: https://github.com/kavinduprabshwara/WasteWise (name only, per user). origin uses its HTTPS .git URL. Main is the working branch. Use git log for the latest short, verified commits. The user wants brief plain-English messages, with no long descriptions (for example, Add welcome and dark mode).

Flutter: D:\Flutter\flutter\bin\flutter.bat. Android SDK: C:\Users\ADMIN\AppData\Local\Android\sdk. Java 21: D:\PC Softwares\Android studio\jbr. Kotlin 2.4.21 / Gradle 8.14 / AGP 8.11.1; JVM17 compiler DSL. kotlin.incremental=false avoids C:/D: plugin cache-root errors. Academic release currently uses template debug signing; store release needs a managed signing key.

Firebase CLI15.35.0 and FlutterFire1.5.0 installed under ignored work/tooling. work/firebase.cmd and work/flutterfire.cmd wrappers. Tests under test/firestore have reproducible pinned npm dependencies; local work/qa fallback exists. Firestore emulator stopped after successful tests.

D: writes/Git/SDK commands need elevated execution in this environment. Never stage work/, caches/build output, secrets or the user's unrelated root image “Misty Pavilion in a Jade Forest-1.png”. One-off migration scripts in C:/Users/ADMIN/Documents/Codex are not idempotent; do not rerun them.

## Verification and immediate follow-up

39 Flutter tests and 23 Firestore security/workflow scenarios passed; static analysis clean. Web and release APK builds passed. Native app installed/opened, user signup/profile confirmed, coordinator bootstrap completed. Latest APK version 1.0.0+2.

Live browser authentication/session isolation and resident request persistence passed. Full real-browser four-role sequence and optional photo upload still await final verification; local security/workflow tests cover the transitions. Headless harness C:/Users/ADMIN/Documents/Codex/wastewise_full_browser.cjs creates and cleans only its own temporary example.com fixture accounts/data. Screenshots/reports remain in ignored work/.

A live appearance check caught a stale generated plugin registrant. flutter clean + pub get + fresh builds corrected it. Live Chrome now confirms Welcome before login, Dark mode saved across reload and login reached with zero page errors. Fresh web and release APK builds passed; the corrected APK was installed on the connected phone. Generated registrants must be regenerated, never hand-edited.

Phone SGUKCMFA6TOFR4IB, model23106RN0DA, currently connected and authorized. Latest release installed with adb install -r and am start. Preserve account data. Xiaomi blocks shell input injection; do not bypass it. Use normal user interaction if needed.

Current UI/staff milestone: tests passed again (39), static analysis clean, saved appearance verified, corrected APK installed. Source/docs are committed with short plain-English messages and pushed to WasteWise. Do not claim the complete live end-to-end flow or optional photo upload verified. The latest whole-flow browser harness created staff accounts and preserved coordinator login, but its dropdown automation still selected Collector for the Centre fixture; that run cleaned up all four temporary accounts.
