# WasteWise Firebase setup

The connected Android app and web dashboard use Firebase project **wastewise-3607f** (WasteWise, project number 824913951773). Email/password authentication is enabled. The default Cloud Firestore Standard database is in **asia-south1**.

## Configuration

- Web: `lib/firebase_options.dart`.
- Android: `lib/firebase_options_android.dart`, `android/app/google-services.json`.
- Android package: `lk.wastewise.wastewise`.
- Rules and indexes: `firestore.rules`, `firestore.indexes.json`, `firebase.json`.

Generated client configuration identifies the project and is included in source. Administrator credentials, OAuth tokens and service-account keys must never be included in the app or Git. Access is enforced by the deployed Firestore rules.

For a different Firebase project, sign in to Firebase CLI and run FlutterFire configuration for Android and web, then update the corresponding generated configuration files. See the official [Flutter setup guide](https://firebase.google.com/docs/flutter/setup).

## Accounts and staff

Public registration always creates a Resident profile. The agreed initial coordinator account is `nebulabloom2k25@gmail.com`; the user has created its profile and trusted coordinator setup has completed.

For a fresh project, a trusted project administrator can run the following after the initial account and profile exist:

```powershell
node tools/set_coordinator.cjs nebulabloom2k25@gmail.com
```

This tool uses the developer's Firebase CLI login. Install `firebase-tools` under ignored `work/tooling/firebase`, or set `FIREBASE_TOOLS_LIB` to its library directory. Never ask users to paste passwords or tokens into chat.

The coordinator then uses **Team → Add Staff** to create Collector and Centre accounts. A separate Firebase Auth instance creates the staff account while the coordinator's session remains signed in. The coordinator's Firestore session writes the assigned staff profile. Temporary credentials are shown once; no password is stored in Firestore. Staff use the shared login screen and may reset their password through email.

There is no public staff-role selector or staff invitation-code flow. Firestore rejects resident self-promotion and unauthorized staff creation.

## Data and workflow

Profiles, requests, trips, immutable events and receipts are stored in Firestore. Requests follow Requested → Scheduled → Collected → Received, with Missed requests available for coordinator rescheduling. Preferred dates remain unconfirmed until scheduling.

Optional compact photos are limited to **200 KB**, stored inline in the request document. Cloud Storage was part of the preliminary technology plan but is not required by this implementation. No Storage billing setup is needed for the current photo approach.

Rules enforce resident ownership, assigned-collector access, centre receipt access, controlled role changes, valid measured weights and atomic audit/receipt records. Guest practice data remains session-only and is never silently migrated to an account.

## Verify and deploy

```powershell
flutter pub get
flutter analyze
flutter test
npm --prefix test/firestore ci
firebase emulators:exec --only firestore --project demo-wastewise "node test/firestore/rules.test.cjs"
firebase deploy --only firestore:rules,firestore:indexes --project wastewise-3607f
flutter build web
flutter build apk --release
```

The emulator tests use a demo project. Java 21 is required. The latest checks passed 55 Flutter tests and 31 Firestore security/workflow scenarios; deployed rules match the resident-only registration and coordinator-created staff flow.

After adding plugins, run `flutter pub get` and rebuild. If a generated plugin registrant remains stale, use `flutter clean`, then `flutter pub get` and rebuild; do not manually edit generated registrants.

Live browser checks also passed the four-role pickup/receipt/report workflow and a separate optional-photo persistence check. All temporary accounts/data were cleaned up; no browser page errors occurred.

## Free automatic planning

The user declined a Blaze upgrade. Billing remains disabled; no Cloud Functions were deployed. Planning executes atomically when a request is submitted. Trusted coordinators publish the `collectorRoster`; `automaticPlans` stores shared area/date slots. These collections expose planning data only, not resident details or staff contact information. Existing private trips/requests remain role-protected.

The rules validate the linked plan/trip, eligible collector, permitted date range, owner and atomic history. A public user cannot publish availability, self-promote, modify an existing plan, forge a collector, or change others’ requests. The 31 emulator scenarios include automatic creation/reuse, nearby manual trips, invalid assignments and coordinator overrides.

All new requests read the published roster. Coordinator sign-in backfills it for older Collector accounts; creating a collector publishes it with the staff profile. A request without an available collector remains Requested and is retried when staff are added or the coordinator refreshes automatic plans. No always-on local computer or paid server is needed for new submissions.
