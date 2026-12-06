# WasteWise testing plan

## Lecturer feedback

Decision: **Approved**. Keep trip planning simple by grouping requests by area. Add a testing plan with sample pickup data. The app previews roads in the planned stop order and uses GPS while the collector map is visible.

## Purpose

Check that each role can complete its part of the request-to-receipt workflow and that other accounts cannot access or change protected records. Check whether representative users understand the main tasks without help.

## Sample data

The accompanying `sample_pickups.json` contains **10 fictitious pickups** in two sample neighbourhoods within one service area: Fort and Richmond Hill, Galle. There are three sample residents and two collectors. No real collection service or contact is represented.

Dates are offsets from a chosen test reference day. The automated fixture tests use 22 November 2026 for repeatability; choose the current day for a manual session. A requested date is a preference; only scheduled records have a confirmed trip date. The dataset is used by local Flutter tests. It is **not automatically uploaded** to the live database. For a manual demo, create separate sample accounts and enter the relevant records through the app.

| Sample | Area | Initial status | Materials | Bags/boxes | Measured kg |
| --- | --- | --- | --- | ---: | ---: |
| sample01 | Fort | Requested | Plastic | 2 | Not received |
| sample02 | Fort | Requested | Paper | 1 | Not received |
| sample03 | Richmond Hill | Requested | Cardboard | 3 | Not received |
| sample04 | Fort | Scheduled | Plastic, Paper | 2 | Not received |
| sample05 | Richmond Hill | Scheduled | Cardboard | 2 | Not received |
| sample06 | Fort | Missed | Paper | 1 | Not received |
| sample07 | Fort | Collected | Plastic, Paper | 2 | Awaiting receipt |
| sample08 | Richmond Hill | Collected | Cardboard | 2 | Awaiting receipt |
| sample09 | Fort | Received | Plastic, Paper | 2 | 3.75 |
| sample10 | Richmond Hill | Received | Cardboard | 3 | 4.00 |

Expected report: **2 received pickups, 7.75 kg total**: Plastic 2.50 kg, Paper 1.25 kg, Cardboard 4.00 kg. Exclude the other eight pickups and all estimated bag counts from measured totals.

## Functional cases

| ID | Task | Expected result |
| --- | --- | --- |
| F01 | Open app, use Get started, sign in | Welcome appears first; the account opens its assigned dashboard. |
| F02 | Register publicly | Account starts as Resident; no public staff-role selector. |
| F03 | Coordinator creates Collector/Centre accounts | Staff use the same login and see their role dashboard; coordinator remains signed in. |
| F04 | Resident saves address and requests a pickup | Address is reused; without a collector it remains Requested; with an eligible trip/collector the saved date is confirmed atomically. |
| F05 | Attach a compact optional image | Image saves with the request and remains after reopening. |
| F06 | Plan a Fort trip and a Richmond Hill trip | Each automatic or manual trip has one area, collector and collection date. No route optimisation is performed. |
| F07 | Submit sample01 with an available collector | Reuse the nearest Fort trip within three days or create one on the preferred date. Save a confirmed date/collector atomically; reject a wrong-area/forged assignment. |
| F08 | Collector opens the pickup map | Assigned pending pickups appear across trips. Pinned homes have road previews when GPS and routing are available. Unpinned pickups stay listed, and each pickup can open directions in Google Maps. |
| F09 | Mark sample04 Missed with a reason | Reason is saved; request remains open; centre receipt is unavailable. |
| F10 | Coordinator reschedules sample06 | New assignment/date are recorded with history; collector can act again. |
| F11 | Mark a scheduled pickup Collected | Centre staff can now record its receipt; preferred bags remain estimates. |
| F12 | Record measured weights for a collected request | One receipt is saved atomically with status/history; repeat receipt is rejected. |
| F13 | Open receipt for sample09 | Shows Plastic 2.50 kg, Paper 1.25 kg, total 3.75 kg and receipt date; copy contains those values. |
| F14 | Check summary with all ten sample pickups | Two receipts, total 7.75 kg, with correct material totals. |
| F15 | Tap dashboard counts and shortcuts | Opens the matching request filter or the role's Trips/Reports/Team screen. |
| F16 | Toggle Dark mode and restart | Choice is remembered; mobile/desktop text and actions remain readable. |
| F17 | Use another resident account / try self-promotion | Cannot read others' records or grant staff access. |
| F18 | Try invalid weights/status jumps/missing history | Server rejects invalid writes; displayed success follows a confirmed save only. |
| F19 | Sign out then sign in as another account | Old account screens and data are removed. |
| F20 | Try invalid form input or a failed connection | Clear error and retry path; no false save confirmation. |

## Test levels and evidence

- **Flutter tests:** forms, role screens at phone/desktop widths, task queues/filters, progress, receipts and summaries using the sample data.
- **Firestore emulator:** role access, ownership, assignments, same-area scheduling, missed/reschedule, measured weights, atomic history and duplicate receipt prevention. Use a demo project, separate from real accounts.
- **Live browser:** temporary sample accounts complete the full four-role workflow and optional photo check. Delete those exact test accounts/data afterward.
- **Android phone:** install the release, check welcome/login, appearance, normal scrolling, maps/gallery and the role workflow using sample accounts. Record observations; do not substitute browser results for device results.

Commands:

```powershell
flutter analyze
flutter test
npm --prefix test/firestore ci
firebase emulators:exec --only firestore --project demo-wastewise "node test/firestore/rules.test.cjs"
flutter build web
flutter build apk --release
```

## Usability session (to be conducted, not a claimed result)

Ask representative residents and people acting as coordinator, collector and centre staff to try the tasks. Do not coach unless they become stuck. Use sample accounts; record their role, task completion, time, help needed and comments without collecting private credentials.

| Role | Task |
| --- | --- |
| Resident | Submit one pickup, find whether its date is confirmed, then find its received weight. |
| Coordinator | Group two same-area requests into a trip, assign a collector and reschedule a missed request. |
| Collector | Find an assigned pickup and record collected or missed with a reason. |
| Centre staff | Find a collected pickup, enter measured weights and check the report. |

Record each task as Completed / Completed with help / Not completed. Aim for main tasks to be completed without help. Any unfinished task, confusing label or wrong expectation becomes a fix and a repeat check. Keep the completed observation sheet as project evidence; do not invent participant feedback.

| Participant code | Role | Task | Result | Time | Help needed | Comment / issue | Retest |
| --- | --- | --- | --- | --- | --- | --- | --- |
| To record | | | | | | | |

## Acceptance

The latest Flutter run passed 82 tests and static analysis found no issues. The last Firestore run passed 31 security/workflow scenarios. The full sample workflow produces correct status/history and received-weight totals. Roles cannot self-promote or access other residents' records. Preferred dates remain unconfirmed until scheduling. Usability issues are recorded and addressed before the final demonstration.

## Additional user requests after proposal approval

The user asked for automatic collector/date assignment on the free Firebase plan, manual staff overrides, in-app home pins and foreground collector GPS. This expands the original implementation without adding automatic route optimisation, an AI model or resident-facing live tracking. Test new submissions with no available collector, a matching trip, a nearby-date trip, concurrent same-area requests and invalid assignments. Check navigation groups cover every pending stop. Human GPS/road-navigation behaviour must be checked on a phone; simulated GPS/tile tests verify UI behaviour only.

## Earlier recorded results

- 61 Flutter tests passed; static analysis clean.
- 31 Firestore security/workflow scenarios passed; updated rules deployed.
- Live temporary-account workflow passed free automatic assignment, persistence, manual trip actions, missed/reschedule, collection, measured receipt, resident updates and report. Zero page errors; four fixture accounts/data cleaned up.
- Map UI tests used simulated GPS and local placeholder tiles. The multiple-home test verifies two valid home pins plus the changing GPS marker, a missing-pin record and exclusion of another collector’s request. Navigation grouping retains all11 stops.
- Fresh web/release APK builds passed; Android1.0.0+3 installed/opened on the connected phone. Receipt mobile layout visually inspected.
- Real moving-phone GPS, Google Maps road navigation and representative-user sessions require human observation. The observation sheet above remains unfilled; no participant feedback is claimed.

Native user check: the owner confirmed that **Use my current location** placed the pin near the correct location. The screenshot displayed approximate GPS accuracy around 330 m, so the home entrance should still be checked manually. The owner reported sparse road labels and chose OpenStreetMap inside the app with external Google Maps directions. Continuous outdoor movement/navigation and representative-user sessions remain unverified.


## Road-route and map-controls checks

- Route geometry: parse the road service’s GeoJSON in longitude/latitude order and render the returned points, distance and duration. An external check using two public sample locations returned a real road route (108 geometry points, approximately2.82km).
- Missing GPS/home pins: do not query or display an invented route. Address directions through Google Maps remain available.
- Unavailable/invalid/rate-limited response: show a useful error; never substitute a straight line.
- Selection races: a late response for the old house cannot replace the newly selected route.
- Rate control: debounce rapid choices; limit moving-location refreshes. Preserve stop order and all stops across groups.
- Controls: + / − and Nearby streets change zoom without changing the chosen home pin. Google Maps reference opens the selected point externally.

All61 Flutter tests passed; the routing/map subset was rerun after final attribution layout changes. Existing31 server-rule scenarios remain applicable and unchanged. Real moving-vehicle/household navigation still requires a manual session; the owner’s correct-current-position check alone is not a road-navigation test.


## Whole-trip route and Start route checkpoint — 23 November

- Full Flutter suite: **74 tests passed**. After fitting the initial camera to the whole route, the **23 map/routing/navigation tests passed again**. Static analysis completed with no issues.
- Eleven-home map case: all eleven saved home pins and their returned road geometry appear together, plus the collector GPS marker. Missing pins stay explicit. A two-trip case keeps all pins visible while routing only the selected trip.
- Navigation cases: same-trip selection, current-location origin, exact ordered coordinates, nine-destination native parts, four-destination browser parts, long-address URL splitting, native failure fallback, cancellation and exclusion of completed/other-collector requests. All 23 stops remain present in grouping tests.
- Large preview case: 101 fictional points retained across sequential 90+11 destination road-service responses. This uses a mock HTTP provider, not a claimed 101-house field trial. Failed/disconnected route sections cannot be replaced by a fabricated line.
- Android package inspected: **versionCode5/versionName1.0.0**,57,772,594 bytes. Fresh web output is generated. Phone installation is pending reconnection; last observed installed version remains+4.
- Google Maps external URL intents returned Status ok on the phone. A multi-stop route screen was not observed reliably before the user switched away. This is not an end-to-end app-button or driven-navigation pass. No participant session or real collection is claimed.

## Android route checklist

Use an authorized Android phone with internet access and location permission. Install `1.0.0+10` with `adb install -r` using the local phone APK to preserve app data. Confirm the installed version, then sign in with a sample Collector account. Use fictional pickups pinned to public locations. Prepare two trips for the same collector, with at least two pinned stops in the first trip. Use ten or more stops in one trip to exercise native Google Maps route parts. Use an older address-only sample pickup to check the missing-pin warning when one is available.

| ID | Check | Expected result |
| --- | --- | --- |
| A01 | From the Collector dashboard, tap **Open pickup map**. | Pending homes from both trips appear together. With a location fix, both road lines and the GPS marker appear. The selected trip is blue and the other is purple. |
| A02 | Select a home, tap **Show trip route**, then use the trip selector. | The home approach changes back to the trip lines. The newly selected trip becomes blue and its stops are numbered. Both trips are still on the map. |
| A03 | Tap **Start route** and inspect the stops in Google Maps. Return to WasteWise and open any remaining parts. | Every pending stop appears in order across the parts. Native Google Maps uses up to nine destinations per part. If opened in a browser, parts use up to four. |
| A04 | Start a route with a pickup labelled **Pin missing**. | The in-app preview skips the missing pin. The launch warns that Google Maps will use the address. Cancelling leaves WasteWise open. |
| A05 | With the map open, walk safely outdoors and observe the GPS marker. If a test drive is arranged, have a passenger observe Google Maps guidance. | The marker follows new fixes in WasteWise. Google Maps guides the driver along the expected route for its current part. Record movement and guidance separately from the launch. |
| A06 | Open a sample pickup's details from the map. Mark it collected and go back. Repeat for the last pending home in that trip. | GPS pauses while details cover the map and resumes on return. The collected pins leave the map after saving. The trip line and selector entry leave once all its pickups are finished. Pickup records remain available in Trips and Pickups. |
| A07 | In the Collector map, use the flag to place a base. Switch between **10 km**, **20 km**, **50 km**, and **All pickups**. Include sample stops on each side of a boundary. | The circle and visible pins follow the selected radius. Routes start at the base. **Start route** still includes every assigned stop in the selected trip. The base remains saved when the map is reopened on the same device. |
| A08 | As a resident, reopen a request form with a saved profile pin. Change the pickup address, then use current location or tap the new entrance and save. | The original address uses its saved pin. Changing the address clears that pin. The form requires a new pin before submitting and the collector sees the new position. |
| A09 | Check each role's Overview, open a secondary tab and a detail screen, then use the app and Android Back controls. | The detail screen closes onto the same tab. Back from the tab returns to Overview. Status counts and shortcuts open the expected views. |
| A10 | With the app open and no pending saves, disconnect internet access and attempt to load a screen that needs the network. Restore connectivity and retry when prompted. | A connection error offers a clear retry action. Cached data may remain available. After reconnecting, the app resumes loading current data. |
| A11 | Open **Environmental benefits** and **About WasteWise** from Settings. Scroll to the end of each page and return with Back. | Both pages and their images are readable. About WasteWise shows NebulaBloom, the developer, the email and the copyright year. **Copy email** copies the displayed address. |

For each check, record the build, date, case ID, result (Pass, Fail or Pending), observed behaviour and any issue. Keep account details and private locations out of shared evidence. These are device checks. Use the separate usability observation sheet for representative-user sessions.
