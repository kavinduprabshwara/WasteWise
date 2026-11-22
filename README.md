# WasteWise

A Flutter Android app and web dashboard for coordinating recyclable pickups.

**Student:** S.T. Kavindu Prabashwara  
**Course:** TICT3153 Software Engineering — ICT Expo 5.0  
**Repository:** [WasteWise](https://github.com/kavinduprabshwara/WasteWise) (private)

## සරල පැහැදිලි කිරීම

WasteWise එකෙන් නිවසේ වෙන් කරලා තියෙන plastic, paper සහ cardboard එකතු කරන්න request එකක් යවන්න පුළුවන්. Coordinator කෙනෙක් ඒකට දිනයක් සහ collector කෙනෙක් පවරනවා. Collector pickup එක collected හෝ missed ලෙස සටහන් කරනවා. Recycling centre එකට ලැබුණාම staff කෙනෙක් ඇත්තටම මැනපු බර දාලා receipt එක සටහන් කරනවා. Resident කෙනාට මේ ප්‍රගතිය account එකෙන් බලන්න පුළුවන්.

This is an academic system for one operator, one recycling centre and a sample service area. Its software records real account/data changes in Firebase. Physical collections require an operating collection partner; the project does not claim that a service is already operating.

## Roles and features

| Role | Available workflow |
| --- | --- |
| Resident | Create an account, save a profile/address/location, submit requests, optionally attach a small photo, and follow dates/status/history. |
| Coordinator | Search requests by area/resident/reference, plan area trips, assign collectors, confirm dates, reschedule missed pickups, manage worker roles and view summaries. Can also record centre receipts. |
| Collector | View assigned trips and requests, open pickup locations in maps, and record collected or missed pickups with a reason. |
| Centre staff | View collected/received pickups, record measured material weights once, and view receipt summaries. |

Public registration creates Resident accounts only. The coordinator uses **Team → Add Staff** to create Collector or Centre staff accounts with their role already assigned. All roles use the same login screen.

## Collection workflow

`Requested → Scheduled → Collected → Received`

A missed pickup becomes **Missed** and remains open for coordinator rescheduling. A resident's preferred date is never a confirmed booking. Scheduling copies a real trip's date and assigned collector into the request. Receipt weights are measured kilograms; estimated bags/boxes are not treated as weights.

Changes are saved with an audit event. Request updates and their history events are atomic. Centre receipt and request completion are also atomic, preventing duplicate receipts and invalid status jumps.

## Opening the app and appearance

An animated welcome screen opens before sign-in. **Get started** opens login, or restores the dashboard when the account is already signed in. **Settings → Dark mode** changes the whole app appearance and saves the choice on the device. Settings is available from both Welcome and the signed-in dashboard.

## Current development checkpoint

- Firebase web and Android apps, email/password authentication and Firestore are configured.
- Profiles, requests, area trips, assignments, missed/rescheduled pickups, centre receipts, summaries and coordinator-created staff accounts are implemented.
- The Android app has been installed and opened on the connected phone. The user created the owner account there and coordinator access has been granted.
- **39 Flutter tests** and **23 Firestore security/workflow scenarios** passed. Static analysis found no issues. Updated rules are deployed.
- Animated Welcome, Get started/login and Dark mode persistence passed live browser checks with no page errors. The corrected release APK was installed on the connected phone.
- Release APK and web builds pass. Live browser checks passed the complete four-role workflow: resident request → scheduling → missed/reschedule → collected → measured receipt → report and live resident updates. A separate check saved an optional photo and verified persistence after refresh. Temporary test accounts/data were removed; no browser page errors occurred.
- Guest practice mode remains an explicit, session-only exploration option. Signed-in accounts use Firebase.

## Technology and data

- Flutter 3.41.7 / Dart 3.11.5, Material 3 and the existing green/mint theme.
- Firebase Authentication for email/password accounts, session restoration and password reset.
- Cloud Firestore for profiles, pickup requests, trips, immutable events and receipts.
- `image_picker` for optional photos, `url_launcher` for map locations and `shared_preferences` for saved appearance.
- Compact photos are limited to **200 KB** and stored inline in the request document. This implementation does not require a Cloud Storage bucket or service-account key in the app.

Firestore collections:

```text
profiles/{uid}                         Account details and controlled role
requests/{requestId}                   Request, assignment, dates, status and weights
requests/{requestId}/events/{eventId}   Immutable workflow history
trips/{tripId}                         Area, date and assigned collector
receipts/{requestId}                   One measured receipt per pickup
```

Residents can access their own records. Collectors can access assigned requests. Centre staff can access pickups awaiting receipt or already received. Coordinators manage the operator workflow. Rules reject self-promotion, forged owners/statuses, invalid weights and missing audit/receipt records.

## Run locally

Open `D:\NebulaBloom\wastewise` in VS Code or Android Studio, then:

```powershell
flutter pub get
flutter run -d chrome
```

For Android, enable USB debugging, connect the phone and allow the debugging prompt:

```powershell
flutter devices
flutter run -d <device-id>
```

For an installable release APK:

```powershell
flutter build apk --release
```

The academic Android build currently uses the template's debug signing configuration. A separately managed production signing key is needed before a store release.

The project uses Kotlin 2.4.21 with Gradle 8.14 and AGP 8.11.1 for compatibility with the Firebase Android libraries. Kotlin incremental compilation is disabled because plugin sources are cached on C: while this project is on D:.

## Account and staff setup

1. Public users create Resident accounts in the app and finish their profiles.
2. The agreed initial coordinator email is `nebulabloom2k25@gmail.com`.
3. A trusted Firebase project administrator runs the initial setup tool after that profile exists:

```powershell
node tools/set_coordinator.cjs nebulabloom2k25@gmail.com
```

The setup tool uses the developer's Firebase CLI sign-in. Local CLI tools are installed under ignored `work/tooling/firebase/`. On a fresh checkout, install `firebase-tools` there or provide its library directory through `FIREBASE_TOOLS_LIB`. No administrator token or password is stored in source.

4. The coordinator opens **Team → Add Staff**, enters the staff name, email and phone, selects Collector or Centre staff, and creates the account. The temporary password is shown once for the coordinator to share privately; passwords are not saved in Firestore.
5. Staff sign in through the same login screen. Their assigned dashboard opens automatically. Staff can use **Forgot password** to choose their own password through their email account. The existing Team role editor is available for trusted role corrections.

After a role change, the account's dashboard updates automatically. Each account has separate navigation/data access; previous account screens are removed on sign-out or account changes.

## Demonstration

1. As a resident, create a pickup request using the saved address. Show that its preferred date is unconfirmed.
2. As coordinator, create an area trip with a collector and date, then schedule the request onto it.
3. As collector, open the assigned pickup. Demonstrate a missed pickup with a reason, followed by coordinator rescheduling.
4. Mark the rescheduled pickup collected.
5. As centre staff or coordinator, record actual kilograms for the requested materials.
6. Show the resident's **Received** status, collection history and the measured-weight summary report.

Reports can be filtered by receipt month and copied as CSV for a spreadsheet. Unreceived pickups are excluded from weight totals.

## Verification

```powershell
flutter analyze
flutter test
flutter build web
```

Firestore rules tests require Node.js, Firebase CLI and Java 21. These tests use a `demo-` project and do not modify the live database:

```powershell
npm --prefix test/firestore ci
firebase emulators:exec --only firestore --project demo-wastewise "node test/firestore/rules.test.cjs"
```

The tests check role access, owner-filtered queries, attempted privilege escalation, invalid requests, collector assignments, complete/missed/rescheduled workflows, atomic audit history, valid measured weights and duplicate receipt prevention.

## Code map

```text
lib/main.dart                          Platform Firebase startup
lib/preferences.dart                   Saved appearance and preference scope
lib/screens/welcome_screen.dart        Animated welcome and Get started
lib/screens/settings_screen.dart       Dark mode and profile settings
lib/firebase_options*.dart             FlutterFire-generated client configuration
lib/services/resident_auth.dart        Authentication adapter and safe errors
lib/resident_access.dart               Sign-in/guest gate and account isolation
lib/connected_app.dart                 Profile gate and role changes
lib/models/collection.dart             Connected workflow models and validation
lib/data/collection_repository.dart    Firestore streams and atomic writes
lib/screens/connected_home.dart        Role dashboards, trips, team and summaries
lib/screens/cloud_request_screen.dart  Persistent resident request form
lib/screens/profile_editor.dart        Saved account/address/location details
lib/screens/collection_detail_screen.dart
lib/screens/workflow_dialogs.dart      Staff scheduling, pickup and receipt actions
lib/widgets/                          Shared visual components
test/                                 Flutter and Firestore rules tests
tools/set_coordinator.cjs              Trusted initial coordinator setup
firestore.rules                       Server-enforced access and workflow rules
```

The earlier `app.dart`, `PickupStore` and resident screens support explicit guest practice only. They do not provide connected account storage.

## Scope boundaries and reference files

Payments, live vehicle tracking, automatic route optimisation, AI classification and sensor hardware are outside this project. Area trips are manually grouped by the coordinator. Location input stores coordinates; maps open externally.

- [Project handover and current work](PROJECT_CONTEXT.md)
- [Firebase setup details](docs/FIREBASE_SETUP.md)
- [Submitted proposal](docs/WasteWise_Project_Proposal2022ICTS28.pdf)
- [Kotlin/Gradle compatibility](https://kotlinlang.org/docs/gradle-configure-project.html)

## Development history

Use clear commits after verified development steps, and push them to the private **WasteWise** repository. Credentials, local tools, dependency caches and build output stay excluded from Git. APKs and private test screenshots are not source commits. Anonymous welcome previews are included in docs. Keep commit messages short and in simple English, such as `Add welcome and dark mode`.
