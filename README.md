# WasteWise

WasteWise is a Flutter Android application and responsive web dashboard for coordinating household recyclable pickups. It connects residents, collection workers, coordinators and recycling centre staff through one shared workflow.

Developed by S.T. Kavindu Prabashwara under **NebulaBloom** for TICT3153 Software Engineering — ICT Expo 5.0.

## How it works

1. **Resident** — Creates an account, saves a pickup address and home pin, and submits a request for plastic, paper or cardboard. An optional photo can be attached. The resident can track the confirmed date, collection status, history and receipt.
2. **Coordinator** — Manages staff, pickup requests and area trips. Automatic planning groups requests by area and date and assigns an available collector. The coordinator can manually adjust assignments and reschedule missed pickups.
3. **Collector** — Views assigned pickups and home pins on a map, opens driving directions in Google Maps, and records each pickup as collected or missed.
4. **Centre staff** — Records the measured material weights after collection. The app creates a receipt and updates the resident's request and the collection report.

```text
Requested → Scheduled → Collected → Received
                ↓
              Missed → Scheduled
```

A preferred date becomes confirmed when the trip and collector are saved. Staff use a common login screen and their assigned role determines which dashboard opens. Public registration creates Resident accounts. Coordinators create Collector and Centre staff accounts through **Team → Add Staff**.

## Features

- Responsive role-based dashboards with saved light and dark appearance.
- Free automatic area and date planning with manual coordinator overrides.
- Foreground collector GPS, saved home pins, selectable collector base, road route previews and Google Maps navigation. Map radius options include 10 km, 20 km, 50 km and All pickups.
- Immutable collection history, measured-weight receipts, monthly reports and CSV export.
- Environmental benefits, privacy information and About WasteWise in Settings.

## Technology

| Component | Technology |
| --- | --- |
| Application | Flutter / Dart, Material 3 |
| Accounts | Firebase Authentication |
| Database | Cloud Firestore with role-based security rules |
| Maps | OpenStreetMap, OSRM and external Google Maps directions |
| Planning | Rule-based Firestore transactions on the Firebase Spark plan |

The app is designed for one collection operator and one recycling centre. Sample records support academic demonstrations. Actual collection and receipt outcomes depend on the responsible staff recording them.

## Get WasteWise

### Android

[**Download WasteWise for Android (APK)**](https://github.com/kavinduprabshwara/WasteWise/releases/download/v1.0.0-build10/WasteWise-1.0.0-build10.apk)

Version 1.0.0+10 is a test build. Sign in to GitHub with an account that has access to this private repository, download the APK on your Android phone, and open it to install WasteWise. If prompted, allow installation from your browser. [Release details](https://github.com/kavinduprabshwara/WasteWise/releases/tag/v1.0.0-build10).

### Web

WasteWise runs in a web browser at [wastewise-hazel.vercel.app](https://wastewise-hazel.vercel.app). The hosted web application uses the same Firebase project and role-based workflow as the Android build.

## Demonstration and testing

1. Sign in as Coordinator and add a sample Collector and Centre staff member.
2. Register sample Residents, save their home pins and submit requests in the same area.
3. Review the automatically planned trips as Coordinator and demonstrate a manual override if needed.
4. Sign in as Collector, open the pickup map and show navigation. Mark a sample request missed, reschedule it as Coordinator, then mark it collected.
5. Sign in as Centre staff and record sample measured weights. Open the receipt and reports.
6. Sign in as Resident and show the Received status, collection history and receipt.

The latest local verification recorded **82 passing Flutter tests**, clean static analysis and **31 previously passing Firestore security/workflow scenarios**. Android and web build **1.0.0+10** passed. The APK was installed and opened on the owner's phone on 20 December 2026. The owner subsequently reported completing manual testing. Detailed task observations and representative-user feedback can be recorded using the testing plan.

- [Testing plan and Android checklist](docs/testing/TESTING_PLAN.md)
- [Fictitious pickup dataset](docs/testing/sample_pickups.json)
- [Firebase emulator and rules testing](docs/FIREBASE_SETUP.md)

## Project documentation

- [Submitted project proposal](docs/WasteWise_Project_Proposal2022ICTS28.pdf)
- [WasteWise project report](docs/WasteWise_Project_Report.pdf)
- [WasteWise project report Word version](docs/WasteWise_Project_Report.docx)
- [Firebase configuration and setup](docs/FIREBASE_SETUP.md)
- [Detailed development notes and checkpoints](PROJECT_CONTEXT.md)

## Developer

**NebulaBloom** — S.T. Kavindu Prabashwara

Contact: nebulabloom2k25@gmail.com

© 2026 NebulaBloom


## Demo Accounts

These are test accounts for trying each role at the live app: https://wastewise-hazel.vercel.app

| Role | Email | Password |
| --- | --- | --- |
| Collector | collector.test@example.com | 12345678 |
| Centre staff | centre.test@example.com | 12345678 |
| Resident 1 | resident1.test@example.com | 12345678 |
| Resident 2 | resident2.test@example.com | 12345678 |
| Resident 3 | resident3.test@example.com | 12345678 |

The Coordinator demo account is available from the project report / on request.
