# WasteWise

A Flutter Android app and web dashboard for coordinating recyclable pickups.

**Student:** S.T. Kavindu Prabashwara  
**Course:** TICT3153 Software Engineering — ICT Expo 5.0  
**Repository:** [WasteWise](https://github.com/kavinduprabshwara/WasteWise) (private)

## සරල පැහැදිලි කිරීම

WasteWise එකෙන් නිවසේ වෙන් කරලා තියෙන plastic, paper සහ cardboard එකතු කරන්න request එකක් යවන්න පුළුවන්. System එක area සහ preferred date අනුව trip එකක් සහ collector කෙනෙක් ස්වයංක්‍රීයව පවරනවා. Coordinator කෙනෙකුට ඒවා වෙනස් කරන්නත් පුළුවන්. Collector pickup එක collected හෝ missed ලෙස සටහන් කරනවා. Recycling centre එකට ලැබුණාම staff කෙනෙක් ඇත්තටම මැනපු බර දාලා receipt එක සටහන් කරනවා. Resident කෙනාට මේ ප්‍රගතිය account එකෙන් බලන්න පුළුවන්.

WasteWise is designed for one collection operator and one recycling centre. Development uses a sample service area. A public launch requires an operator and service area that can handle real pickup requests.

## Roles and features

| Role | Available workflow |
| --- | --- |
| Resident | Create an account, save a profile/address/location, submit requests, optionally attach a small photo, and follow dates/status/history. |
| Coordinator | Search requests by area/resident/reference, plan area trips, assign collectors, confirm dates, reschedule missed pickups, manage worker roles and view summaries. Can also record centre receipts. |
| Collector | View assigned trips/home pins and foreground GPS, open Google Maps directions, and record collected or missed pickups with a reason. |
| Centre staff | View collected/received pickups, record measured material weights once, and view receipt summaries. |

Public registration creates Resident accounts only. The coordinator uses **Team → Add Staff** to create Collector or Centre staff accounts with their role already assigned. All roles use the same login screen.

## Collection workflow

`Requested → Scheduled → Collected → Received`

A missed pickup becomes **Missed** and remains open for coordinator rescheduling. A preferred date becomes confirmed only when a trip and registered collector are saved with the request. The default planner does this automatically; coordinators can also schedule or reassign manually. Receipt weights are measured kilograms; estimated bags/boxes are not treated as weights.

Changes are saved with an audit event. Request updates and their history events are atomic. Centre receipt and request completion are also atomic, preventing duplicate receipts and invalid status jumps.

Residents enter their neighbourhood or town in **Settings → Your profile → Area**. A new pickup starts with that area and saved address. The planner groups requests by the saved area name. Residents set a home pin before submitting. A saved pin is reused for the saved address. If the address changes, choose a pin for the new address. Collector routing appears in the Collector dashboard and Coordinator trip tools. Residents track requests, dates, history and receipts in their own dashboard.

## Opening the app and appearance

An animated welcome screen opens before sign-in. **Get started** opens login, or restores the dashboard when the account is already signed in. **Settings → Dark mode** changes the whole app appearance and saves the choice on the device. Settings is available from both Welcome and the signed-in dashboard.

Each role has a distinct Overview style. The Resident dashboard highlights **Request pickup** alongside a recycling photo. Staff dashboards keep their role-specific shortcuts and queues. Dashboard animations follow the device's reduced-motion setting. **Back** closes an open detail or settings page, and returns a secondary dashboard tab to Overview.

Long request lists build visible cards as you scroll and search across the full set of loaded requests. When a service reports a connection error, check the connection and use **Try again** to retry the read. Form errors appear inline while keeping entered details available.

Open **Privacy and data** during resident registration or from **Settings** to see how WasteWise handles profile details, pickup records, photos and map coordinates.

**Settings → Environmental benefits** explains how recycling can conserve resources, divert waste, save energy and reduce production emissions, with examples for plastic, paper and cardboard. The page includes an [EPA recycling reference](https://www.epa.gov/recycle/recycling-basics-and-benefits).

**Settings → About WasteWise** shows the NebulaBloom logo, credits S.T. Kavindu Prabashwara, displays **© 2026 NebulaBloom**, and offers a copy button for the public contact email `nebulabloom2k25@gmail.com`.

## Current development checkpoint

- Firebase web and Android apps, email/password authentication and Firestore are configured.
- Profiles, requests, area trips, assignments, missed/rescheduled pickups, centre receipts, summaries and coordinator-created staff accounts are implemented.
- The Android app has been installed and opened on the connected phone. The user created the owner account there and coordinator access has been granted.
- **82 Flutter tests** passed and static analysis found no issues. The local Firestore demo project previously passed **31 security/workflow scenarios**. Updated rules are deployed.
- Animated Welcome, Get started/login and Dark mode persistence passed live browser checks with no page errors. The corrected release APK was installed on the connected phone.
- The Android **1.0.0+10** local phone APK and web application builds passed. Build 10 was installed on the owner's connected phone on 20 December 2026 with existing app data preserved. Android confirmed the installed version, and the dark-mode Welcome screen was visually confirmed after unlocking. Follow the [Android checklist](docs/testing/TESTING_PLAN.md#android-route-checklist) for the remaining device checks. Live checks previously passed free automatic assignment, the saved home pin/GPS UI (simulated test GPS/tiles), and the measured receipt view.
- Live browser checks passed the complete four-role workflow: resident request → scheduling → missed/reschedule → collected → measured receipt → report and live resident updates. A separate check saved an optional photo and verified persistence after refresh. Temporary test accounts/data were removed; no browser page errors occurred.
- Guest practice mode remains an explicit, session-only exploration option. Signed-in accounts use Firebase.

## Automatic trip planning without paid services

Requests plan themselves at submission, using a Firestore transaction on the existing free Spark plan. No Cloud Functions, service-account key, paid AI API or billing upgrade is used. Normal Firebase free quotas apply.

1. Read the minimal published collector roster (name and availability only; no email, phone or home address).
2. Look for the same area’s nearest existing trip from the preferred date through the next **three days**. This also includes trips manually published by the coordinator.
3. Reuse that trip; otherwise create a trip for the preferred date and select the registered collector with the fewest automatic/published area trips on that date, with a stable tie break.
4. Save the trip, public planning slot, private request/assignment and immutable history atomically. Concurrent requests reuse a shared slot.
5. With no published collector, keep the request Requested. Collector creation, coordinator sign-in and **Trips → Refresh automatic plans** retry waiting requests. Past requests without a suitable future trip remain for manual review.

Collectors are considered available when published from trusted Collector accounts. This is a simple operator default; shift/capacity management is not modelled. Staff can override an individual assignment/date through pickup details. Collected/missed outcomes and measured receipts still require the responsible person’s action.

## Maps and receipts

- **Profile / Request pickup → Choose home pin on map:** use current location or tap the house entrance, then save. Check GPS accuracy and adjust the pin. New requests require a pin. Saved profile coordinates are reused until the pickup address is edited.
- **Collector overview → Open pickup map** shows pending pickups from all assigned trips. **Trips → Open trip map** opens a single trip. Use **My location** or **Show all homes** to change the view. After a saved **Collected** or **Missed** update, the pickup leaves the map. The trip disappears from the map after its last pending pickup. Its records stay available under Pickups and Trips.
- In the Collector map, tap the flag to choose or change a **Collector base**. Its pin is saved on the device for that account. Choose **10 km** (default), **20 km**, **50 km**, or **All pickups**. The circle uses straight-line distance from the base. This filters the map without changing assigned trips or pickup dates. Older pickups without coordinates are available under **All pickups** and use address directions.
- The overview draws a separate OSRM road line through each trip's pinned pending homes. The selected trip is blue with numbered stops and an estimated distance/time. Other trips are purple and use the GPS fix at the time their previews were loaded. Select the area/date to change the active trip. Select a home to preview its approach, then use **Show trip route** to restore the trip lines. Missing pins are excluded from road previews. Routes follow the app's stop order and use returned road geometry.
- **Collector overview / Trips / pickup map → Start route:** opens Google Maps through the selected trip’s pending pickups. With a collector base, the first part starts there. Later parts use the device location. Every assigned stop in the selected trip stays in the navigation, including stops outside the selected radius. Native Google Maps parts contain at most **nine destinations** and browser parts at most **four**. Long encoded addresses may require smaller parts. Older requests with missing pins show an address warning. Google Maps may show its own route preview or Start action.
- GPS and route requests pause while pickup details cover the map or the app is backgrounded. GPS resumes when the map is visible again. WasteWise does not store the collector’s GPS in Firestore. Google Maps handles its own navigation while open.
- **Received pickup → View centre receipt:** measured material totals and receipt date, with a Copy receipt action. Pending pickups cannot produce receipts.

The home-pin picker includes **View in Google Maps**, + / − zoom and **Nearby streets** controls. Road/place names depend on the provider’s recorded data; zoom cannot invent missing names. Current location starts with surrounding street context, and approximate GPS fixes are labelled. Tap **Save this home pin**, then **Save profile** to retain the pin for future requests.

Google Maps limits are documented in [Maps Help](https://support.google.com/maps/answer/144339?co=GENIE.Platform%3DAndroid&hl=en) and [Maps URLs](https://developers.google.com/maps/documentation/urls/get-started). No stop order optimisation is claimed.

Embedded Google Maps was discussed, and the user declined billing/card setup. The app keeps OpenStreetMap maps and external Google Maps links, which need no Maps API key. No billing, paid Maps SDK, Places or Routes API was enabled.

Road routing defaults to the public OSRM service for this non-commercial academic project. It is best-effort and limited to reasonable use. The map debounces requests by 1.1 seconds, loads trip previews in sequence with a gap and reuses other-trip previews until their pins change or the collector taps refresh. The selected route refreshes after at least 40 metres and 15 seconds of GPS movement. Set `--dart-define=ROUTING_BASE_URL=...` to an appropriate OSRM-compatible service for later operating use. The GPS point and pinned home coordinates are sent over HTTPS to the route provider to calculate the road paths. See the provider’s [usage/privacy details](https://routing.openstreetmap.de/about.html).

Missing GPS or failed/rate-limited route responses show a clear message and leave the Google Maps alternative available. Unpinned homes remain listed, while the whole-trip road preview covers the pinned homes only. The app never draws an invented straight-line route as a fallback. Late responses from an earlier selection are ignored. Very large trip previews use sequential road-service sections of up to 90 destinations, with a 1.1-second gap and an identical returned road endpoint between sections; a failed or disconnected section produces an error rather than an invented connector. Provider limits and availability still apply.

The map uses `flutter_map` with OpenStreetMap tiles, visible attribution, an app-specific User-Agent and built-in normal-view caching. No bulk download/offline-map feature is provided. Change the provider with `--dart-define=MAP_TILE_URL=...` if needed. Map tiles and navigation need internet; public OSM availability is best-effort.

## Lecturer feedback and sample testing

The lecturer approved the proposal and asked to keep area trip planning simple and add a testing plan with sample pickup data. [Testing plan](docs/testing/TESTING_PLAN.md) and [10 fictitious pickups](docs/testing/sample_pickups.json) are included. The sample report totals **7.75 kg**, excluding unreceived estimates. Representative-user usability sessions still need to be conducted and recorded; automated tests are not participant feedback.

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
collectorRoster/{uid}                  Published name/availability only
automaticPlans/{area_date_slot}        Shared area/date/collector planning slot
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

For an Android release APK, configure `android/key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Resolve a relative `storeFile` path from `android/`. Keep this file and the keystore private and back up the production key securely.

```powershell
flutter build apk --release
```

For a local phone check against an existing debug-signed installation, explicitly opt in to debug signing for the build and then clear the option:

```powershell
$env:WASTEWISE_LOCAL_SIGNING = 'true'
try { flutter build apk --release } finally { Remove-Item Env:WASTEWISE_LOCAL_SIGNING }
```

Use the same production signing identity for later Android updates. Android treats the production signature as different from the existing test signature. Test builds use the same package name, so install the first production build on a clean test device or verify a migration path before replacing an existing local install.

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

1. As a resident, save a home pin and submit a pickup using the saved address. With an available collector, show the automatically confirmed trip/date; without one, show Requested.
2. As coordinator, show area grouping, then demonstrate an optional manual trip and assignment/date override.
3. As collector, open **Open pickup map** to show pending trips and road lines. Open an assigned pickup and demonstrate a missed pickup with a reason, followed by coordinator rescheduling.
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

## Public release preparation

Public distribution is deferred while the app is completed. Before launch, confirm the operator, supported areas, team and public support contact. Check Android and browser workflows with representative users, including location permissions, the all-trip map and Google Maps handoff. Confirm an appropriate routing provider and publish the privacy notice and account deletion process. The in-app **Privacy and data** screen documents current behaviour.

Choose the public distribution channel when these decisions are ready. Android distribution uses a managed signing key. A hosted web release can use Firebase Hosting within Spark quotas. If Google Play is chosen, check the account, testing and user-data requirements. [Android signing](https://developer.android.com/studio/publish/app-signing) · [Firebase Hosting quotas](https://firebase.google.com/docs/hosting/usage-quotas-pricing) · [Google Play user data](https://support.google.com/googleplay/android-developer/answer/10144311)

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
lib/data/automatic_planning.dart       Free area/date grouping and assignment
lib/screens/pickup_map_screen.dart     Whole-trip road route, pins and foreground GPS
lib/widgets/start_route_button.dart    Trip selection and complete Maps route parts
lib/services/google_maps_launcher.dart Native Android Maps / browser fallback
lib/services/pickup_navigation.dart    Pending stop selection and URL grouping
lib/screens/location_picker_screen.dart Home pin selection
lib/screens/receipt_screen.dart        Measured centre receipt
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

Payments, live vehicle tracking, automatic route optimisation, AI classification and sensor hardware are outside this project. Area trips use simple automatic area/date grouping, with manual coordinator planning and overrides. Foreground collector GPS and home pins were added at the user’s request; turn-by-turn navigation opens Google Maps. There is no route optimisation or AI model.

- [Project handover and current work](PROJECT_CONTEXT.md)
- [Firebase setup details](docs/FIREBASE_SETUP.md)
- [Submitted proposal](docs/WasteWise_Project_Proposal2022ICTS28.pdf)
- [Kotlin/Gradle compatibility](https://kotlinlang.org/docs/gradle-configure-project.html)

## Development history

Use clear commits after verified development steps, and push them to the private **WasteWise** repository. Credentials, local tools, dependency caches and build output stay excluded from Git. APKs and private test screenshots are not source commits. Anonymous welcome previews are included in docs. Keep commit messages short and in simple English, such as `Add welcome and dark mode`.
