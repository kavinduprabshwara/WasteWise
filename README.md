# WasteWise

A Flutter academic prototype for coordinating household recyclable pickups.

**Student:** S.T. Kavindu Prabashwara  
**Registration number:** 2022ICTS28  
**Course:** TICT3153 Software Engineering — ICT Expo 5.0  
**Project folder:** `D:\NebulaBloom\wastewise`

## App එක ගැන සරලව

WasteWise කියන්නේ නිවසේ වෙන් කරලා තියෙන plastic, paper සහ cardboard එකතු කරගෙන යන්න request එකක් යවන්නත්, පසුව එම request එකේ ප්‍රගතිය බලන්නත් සැලසුම් කරන app එකක්.

දැනට user කෙනෙකුට pickup request එකක් හදලා, ඒකේ විස්තර සහ status එක බලන්න පුළුවන්. Requests දැනට app එක ක්‍රියාත්මක වන session එක තුළ පමණක් තබාගන්නවා. Refresh හෝ restart කළාම ඒවා නැති වෙනවා. Firebase setup එක ආරම්භ කරලා තිබුණත් user login සහ cloud saving තවම සකස් කරලා නැහැ.

## Purpose

WasteWise is designed to make recyclable pickup coordination easier to follow: a resident submits a request, a coordinator schedules it, a collector records the pickup, and centre staff confirm the received materials and measured weight.

This is an academic prototype for a sample service area with one operator and one collection centre. No real collection partner or operational pickup service is currently connected.

## Intended workflow

1. **Resident:** Select plastic, paper and/or cardboard; enter an estimated number of bags or boxes, pickup address, preferred date and optional notes.
2. **Coordinator:** Review the request, confirm a collection date and assign a collector.
3. **Collector:** Record a completed or missed pickup. A missed pickup can be rescheduled.
4. **Centre staff:** Confirm receipt and record the actual measured weight.
5. **Resident:** Follow the request's progress.

The planned main status journey is:

`Requested → Scheduled → Collected → Received`

A preferred date is a request from the resident. It becomes a confirmed collection date only after coordinator scheduling is implemented and the coordinator confirms it.

## Work completed so far

### Resident app

- Flutter project with web and Android scaffolds.
- English Material 3 interface with forest green, mint and warm off-white colours.
- Responsive resident overview with material shortcuts and recent requests.
- Bottom navigation on small screens and a navigation rail on wider screens.
- Three-step pickup request form: materials and quantity, address and preferred date, optional notes.
- Input validation: at least one material, 1–10 bags or boxes, a non-empty address, and a date from today to 90 days ahead.
- Session request IDs such as `WW-0001`.
- Newest-first request history, request details and a collection journey display.
- Practice-mode notices explaining the current limits.

### Firebase preparation and startup

- Added `firebase_core`, `firebase_auth` and `cloud_firestore` dependencies.
- Created the Firebase project **WasteWise**, ID `wastewise-3607f`.
- Completed Firebase CLI sign-in for development setup. This is separate from resident sign-in inside the app.
- Registered a web app and generated `lib/firebase_options.dart` and `firebase.json` using FlutterFire.
- Added Firebase initialization to web startup, with a loading screen, retry action and an option to continue in practice mode if initialization fails.
- Other platforms currently open the resident practice app without Firebase initialization.

The configuration and initialization code are present. A successful live web startup still needs verification. Firebase initialization alone does not implement resident authentication or cloud storage.

### Checks and supporting material

- Automated tests exist for the resident request flow, validation, responsive layouts, session storage and Firebase startup success/retry/practice fallback.
- The earlier resident milestone passed seven tests, static analysis and a release web build before the latest Firebase startup changes.
- The latest Firebase startup changes still need a complete verification run; the earlier results do not validate those changes.
- Proposal, concept poster and UI previews are available in `docs/`.

## Current behaviour and limits

| Area | Current state |
| --- | --- |
| Create and view pickup requests | Implemented in resident practice mode. |
| Request storage | In memory for the current session; refresh or restart clears requests. |
| Request IDs | Unique within the session; numbering restarts with a new session. |
| Pickup status | New requests stay `Requested`; staff cannot change statuses yet. |
| Preferred date | A preference, not a confirmed booking. |
| Firebase web setup | Generated configuration and startup code are present; live startup verification is pending. |
| Resident registration and login | Not implemented. |
| Cloud saving and account profiles | Not implemented. |
| Coordinator, collector and centre screens | Not implemented. |
| Real collector contact | No real collector is contacted. |

Do not use this prototype to arrange an actual collection. Use sample details when demonstrating it.

## Technology

| Component | Current choice |
| --- | --- |
| App framework | Flutter / Dart |
| UI | Material 3 |
| State and request storage | `ChangeNotifier` with an in-memory `PickupStore` |
| First Firebase target | Chrome web |
| Firebase core | Dependency and startup integration added |
| Firebase Authentication | Dependency added; resident login is planned |
| Cloud Firestore | Dependency added; persistent storage is planned |
| Automated checks | `flutter_test` and Flutter/Dart static analysis |

The project was developed with Flutter 3.41.7 and Dart 3.11.5. The Dart SDK constraint in `pubspec.yaml` is `^3.11.5`.

## Run locally

Open the project folder in VS Code or Android Studio. With Flutter installed and available on your PATH, run:

```powershell
Set-Location 'D:\NebulaBloom\wastewise'
flutter pub get
flutter run -d chrome
```

Web startup attempts Firebase initialization using the generated web configuration. If initialization reports an error, use **Try again** or **Continue in practice mode**.

For Android, start an emulator or connect a device with USB debugging enabled:

```powershell
flutter devices
flutter run -d <device-id>
```

Replace `<device-id>` with the ID shown by `flutter devices`. Android currently uses the resident practice app; Android Firebase configuration is a later step.

## Demo in a minute

1. Open **Overview** and press **Request pickup**, or select a material shortcut.
2. Choose the materials and estimated number of bags or boxes.
3. Enter a sample address and choose a preferred date.
4. Add an optional note and press **Send pickup request**.
5. Open **View request** to show its details and `Requested` status.
6. Open **My pickups** to show the request history for the current session.

Explain that the preferred date needs coordinator confirmation and the later collection stages are pending.

**සිංහලෙන් කෙටියෙන් ඉදිරිපත් කරන්න:**

> “WasteWise එකෙන් නිවසේ තියෙන ප්‍රතිචක්‍රීකරණය කළ හැකි ද්‍රව්‍ය එකතු කරන්න request එකක් යවන්න පුළුවන්. දැනට මම හදලා තියෙන්නේ request එක දාන සහ ඒකේ විස්තර බලන කොටස. ඊළඟට login, data save කිරීම සහ staff workflow එක එකතු කරනවා.”

## Check the implementation

Run these after functional changes:

```powershell
flutter analyze
flutter test
flutter build web
```

Tests are in `test/`. Firebase startup tests use controlled initialization results; they do not prove that a live Firebase account, Authentication provider or Firestore rules are working. Live authentication and persistent storage will need their own checks when implemented.

## Project structure

```text
lib/
  main.dart                         App entry point; web Firebase initialization
  firebase_options.dart             Generated Firebase web configuration
  firebase_startup.dart             Startup loading, retry and practice fallback
  app.dart                          Resident app and responsive navigation
  theme.dart                        Colours and Material theme
  models/pickup_request.dart         Materials, statuses and request model
  data/pickup_store.dart             Session storage and input validation
  screens/
    home_screen.dart                Resident overview
    request_pickup_screen.dart       Three-step request form
    pickups_screen.dart              Request history
    pickup_detail_screen.dart        Request details and collection journey
  widgets/common.dart               Shared interface components

test/
  resident_flow_test.dart            Resident flow and responsive layout tests
  pickup_store_test.dart             Storage and validation tests
  firebase_startup_test.dart         Startup success, retry and fallback tests

docs/
  FIREBASE_SETUP.md                 Incremental Firebase setup guide
  ...                              Proposal, poster and UI previews

PROJECT_CONTEXT.md                  Development context and handover notes
AGENTS.md                           Project development instructions
firebase.json                       FlutterFire configuration metadata
```

Local Firebase/FlutterFire setup tools are under `work/`, which is ignored by version control. They are development tools, not part of the app delivered to residents.

## Next development steps

1. Verify Firebase web startup and rerun tests, analysis and a web build.
2. Add resident email/password registration, sign-in and sign-out.
3. Add resident profiles and persistent pickup requests with access rules so each resident can access their own data.
4. Add coordinator scheduling and collector assignment.
5. Add collector completion, missed pickups and rescheduling.
6. Add centre receipts, measured weights and summaries; optional photos and map locations can follow within the proposal scope.
7. Complete usability evaluation, final testing, SRS, diagrams and Expo presentation material.

Payments, live GPS tracking, automatic route optimisation, AI classification and sensor hardware are outside the initial scope.

## Related files

- [Project context](PROJECT_CONTEXT.md)
- [Firebase setup guide](docs/FIREBASE_SETUP.md) — read alongside the current status above; its setup checkpoints may be updated as work progresses.
- [Submitted project proposal](docs/WasteWise_Project_Proposal2022ICTS28.pdf)
