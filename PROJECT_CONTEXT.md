# WasteWise development handover

Updated 5 December 2026. Owner: S.T. Kavindu Prabashwara, 2022ICTS28. TICT3153 ICT Expo 5.0.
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

55 Flutter tests and 31 Firestore security/workflow scenarios passed; static analysis clean. Web and release APK builds passed. Native app installed/opened, user signup/profile confirmed, coordinator bootstrap completed. Latest APK version 1.0.0+3.

Live browser checks passed authentication/session isolation and the entire four-role workflow: public resident signup; coordinator-created Collector/Centre accounts without losing coordinator login; request persistence; area trip/collector assignment; scheduled date; missed/reschedule; collected; one-time measured receipt; live resident status; report total 3.75 kg. Separate photo check saved an optional image and verified it after refresh. Zero page errors. All four full-workflow fixtures and the separate photo fixture were removed.

Headless harness C:/Users/ADMIN/Documents/Codex/wastewise_full_browser.cjs creates and cleans only its own temporary example.com fixture accounts/data. Reports are ignored work/full-workflow-check.json and work/photo-upload-check.json. Flutter dropdown automation needs ArrowDown (Home/End did not select Centre staff). Photo automation needs a real Playwright filechooser event and trusted click. Neither required an app-source fix.

A live appearance check caught a stale generated plugin registrant. flutter clean + pub get + fresh builds corrected it. Live Chrome now confirms Welcome before login, Dark mode saved across reload and login reached with zero page errors. Fresh web and release APK builds passed; the corrected APK was installed on the connected phone. Generated registrants must be regenerated, never hand-edited.

Phone SGUKCMFA6TOFR4IB, model23106RN0DA, currently connected and authorized. Latest release installed with adb install -r and am start. Preserve account data. Xiaomi blocks shell input injection; do not bypass it. Use normal user interaction if needed.

Current UI/staff milestone is verified, installed on the phone, committed and pushed. The shared login subtitle now says WasteWise account (registration still says Resident). Use git log for the latest short plain-English commit messages.

The user asked whether iPhones can run the app. Explained that Flutter can support iOS, but the current project is Android/web only: no iOS project/configuration or native Firebase connection exists. A native iOS build needs a Mac/Xcode, iOS Firebase setup and device testing. Android APK cannot be installed on iPhone. Publishing the web version is an alternative for an iPhone browser; no web deployment or native iOS work has been requested/completed. Do not claim iOS support is ready.


## Latest active work — 22 November, supersedes older planning defaults

User said continue remaining app work. Lecturer feedback: proposal Approved; keep area grouping simple and add sample data/testing plan. Added docs/testing/TESTING_PLAN.md, sample_pickups.json (10 fictional records; received totals 7.75 kg), role-specific actionable dashboard queues/filter shortcuts, pickup progress and a measured receipt screen with copy.

User then explicitly requested multiple house pins, the collector’s moving GPS location and Google Maps-like directions. Implemented flutter_map8.3.2/latlong2/geolocator14.1.2, map pin picker in profile/request, PickupMapScreen for trips/collector dashboard, foreground GPS with pause/resume, missing-pin honesty and Google Maps navigation in groups of four stops (mobile browser supports three waypoints). No fake road polyline. No collector GPS upload or resident live tracking. Actual moving-phone GPS/navigation still needs a manual device check; automated map tests use simulated GPS and tiles.

User explicitly chose fully automatic collector/date confirmation, with staff override. Initially built/tested an optional Cloud Functions scheduler, but read-only check confirmed billingEnabled:false. User wants no payment. Switched to a free Firestore transaction design; no Blaze/billing changes and no cloud functions deployed. The unused newly-created functions folder was moved safely into ignored work/unused-cloud-functions. Do not restore paid backend code.

Current free planner: lib/data/automatic_planning.dart is a part of collection_repository.dart. Public authenticated collectorRoster contains only name/active/updatedAt. automaticPlans publishes area/date/collector slots (no resident personal/contact data). On resident submit, find nearest same-area trip between preferred date and +3 days, including published manual trips. Otherwise create a shared area/date slot and pick the collector with fewest published trips that day, stable ID tie-break. Trip/plan/request/event save atomically. No available roster -> Requested. Coordinator startup, collector creation and Trips refresh retry old pending requests. Staff still confirm physical collection/missed status/weights manually. Registered published Collector accounts are considered available by default; no shift/capacity model.

User asked whether AI should plan nearby trips/dates. Recommended this simple rule-based automatic planner (free, explainable, matches lecturer’s area-grouping request). Do not claim AI is used. No external AI provider/key was requested or added.

Latest source checks: 55 Flutter tests passed; 31 Firestore rule/workflow scenarios passed, including linked auto plan/trip creation, reuse without exposing private trips, forged values denied, nearby manual trip reuse and staff override. Dart analysis clean. Updated rules deployed to wastewise-3607f successfully (one harmless unused helper parameter warning). Functions tests in discarded optional backend are not the evidence for the final free mechanism.

FINAL VERIFIED CHECKPOINT: Web and release APK builds succeeded. A temporary Google DNS/download failure recovered on Flutter’s retry; Android Platform35 was installed as required by the new location plugin. APK version1.0.0+3 (54.5 MB, 57,166,066 bytes) installed with adb install -r and opened successfully on SGUKCMFA6TOFR4IB. dumpsys confirms versionCode3/versionName1.0.0. Preserve the user’s account/profile on later updates.

Updated live four-role browser run passed: trusted staff creation; free automatic collector/area-trip/date assignment during request save; request persistence; saved home pin and live GPS UI (simulated GPS/tiles); manual trip planning/scheduling; missed/reschedule; collection; measured receipt; resident live update and receipt view; total3.75kg report. Zero page errors. All four temporary accounts and exact associated requests/events/receipts/trips/automaticPlans/roster entries were cleaned up. Earlier separate photo persistence check passed before this milestone; photo data format is unchanged.

Additional targeted map test passed with TWO valid assigned house pins plus the moving GPS marker, one explicitly missing pin, and another collector’s request excluded. Navigation grouping tests retain all11 stops as4+4+3, respecting Google Maps mobile waypoint limits. Full Flutter suite55 passed; all31 rules scenarios passed. Static analysis clean. Real outdoor GPS/road navigation has NOT been observed by the agent. User was asked asynchronously to check Settings → Your profile → Choose home pin on map → Use my current location and report whether the pin is near their position; the user subsequently confirmed that the current-location pin appears near the correct place (see latest feedback below). No location/address is requested in chat.

Source commits pushed:4d10a51 Add maps and auto trips; e7171b8 Test multiple home pins. Lecturer testing plan and current documentation are committed separately with short simple English messages. User’s unrelated root “Misty Pavilion in a Jade Forest-1.png” remains untracked and untouched. work/, builds, QA screenshots and credentials stay ignored. No running emulator or QA process remains. Do not rerun old migration scripts; they are not idempotent.

Remaining validation: user/representative participant GPS and navigation/usability sessions, recorded honestly in docs/testing/TESTING_PLAN.md. Do not claim participant testing or real household collection partnership is complete. The new functional app/map/auto-planning milestone is otherwise built, installed, secured, tested and pushed. iOS native and web hosting have not been requested/implemented.


## Latest user feedback — map labels and Google Maps

User confirmed the native current-location pin appears near the correct place. This is a user-reported current-position check, not a driven-route/continuous movement test. Native screenshot showed OSM rendering roads and one named road, coarse GPS accuracy around330m; some minor roads lacked names. Do not infer the user's exact home from the screenshot or commit screenshots (ignored work/phone_map_check.png contains private profile/location data).

User now asks whether Google Maps can be used inside WasteWise. Official docs verified: native Maps SDK needs a Google Cloud billing-enabled project plus restricted API key; current basic Maps SDK SKU has unlimited free usage, whereas routes/places/web services have separate pricing. External Maps URLs do not need an API key and already support Google Maps navigation. No billing or provider change has been performed.

An async question is pending: user can choose embedded Google Maps with the required billing setup, or keep no billing/card setup and external Google Maps directions. Earlier no-payment preference persists until clarified. Do NOT enable billing or paid services without the user's choice. A separate Maps-only Google Cloud project would keep the existing Firebase Spark project isolated if the user chooses setup. No Google Maps key is configured. The previously discussed OSM zoom-controls/Google reference button were only proposed, NOT implemented, because the user steered toward the Google Maps provider first. Current APK remains1.0.0+3 and source head has maps/auto planning completed.

Sources checked: https://developers.google.com/maps/documentation/android-sdk/get-api-key ; https://developers.google.com/maps/billing-and-pricing/pricing ; https://developers.google.com/maps/documentation/urls/get-started . Reverify prices if much later. Do not promise every street has a name on any provider.


## Final map/routing direction — supersedes pending Google Maps question

User explicitly declined billing/card setup for embedded Google Maps and chose external Google Maps directions. Do not ask again or enable billing. Current-position pin was reported correct; native screenshot showed sparse OSM labels and GPS accuracy around330m. Screenshots with private profile/location data are ignored work/ files, never Git artifacts.

User then explicitly asked to show the road path INSIDE WasteWise. Added RoadRouteService (http/OSRM HTTPS driving route) and RoutePreview (1.1s debounce, >=40m plus>=15s GPS reroute interval, ignores stale responses, pauses/disposes with screen). PickupMap draws the returned GeoJSON road polyline with OSRM/OSM attribution and map-issue links; native HTTP uses a distinct WasteWise User-Agent, web keeps browser identification. Distance/time are estimates, no live traffic. Selecting a house draws GPS-to-house; otherwise route the current group of up to4 pending stops. No missing-pin geocoding or fabricated straight-line fallback. Errors retain external Google Maps navigation. Provider is configurable via ROUTING_BASE_URL. Public OSRM is for reasonable non-commercial academic use with best-effort availability, not a promised commercial SLA. Coordinates are sent to the routing provider, not persisted as collector tracking in Firestore.

Map UI also has + / − and Nearby streets controls, a View in Google Maps button in the home-pin picker, zoom16 street context after GPS, and a clearer approximate-location note. Provider road-name gaps are not app-controlled; do not promise every street name. The picker saves the choice into the form; the user must also Save profile to persist it.

Version1.0.0+4 includes these map changes. All61 Flutter tests passed, including routing parsing/failure/races/debounce and rendered road geometry; the final10 map/routing tests passed again after attribution layout correction. Static analysis clean. Existing31 Firestore security tests/rules are unchanged. A real HTTPS route query using public sample points returned Ok with108 road points/2818.5m. User-specific driving routes have NOT been physically observed.

Fresh web/APK builds and installation were completed for this milestone before committing. Preserve auth/profile with adb install -r. Source is committed with the user-requested short English message Add driving routes; documentation is updated separately. The old source/user PNG remains untouched. No Google Maps SDK key, billing account change, Cloud Functions or paid AI service was introduced.


## Current whole-trip route checkpoint — 23 November

User requested Start route → Google Maps with all assigned houses/roads, reiterated automatic short English commits/pushes without reminders, then clarified that all house pins and their road path should appear on the same WasteWise map. Implemented source version1.0.0+5. This supersedes the older four-stop in-app preview: the selected trip now routes ALL pinned pending stops together, with numbered pins, initial route camera fit, optional trip selector and Show trip route after selecting one home. Missing pins remain listed and explicitly excluded from the road preview; addresses can still be sent to Google Maps after a warning. RoadRouteService retains returned road geometry and supports sequential sections of90 destinations for large previews,1.1s spacing, endpoint continuity checks and cancellation. No route optimisation or fake connector.

StartRouteButton is shared by collector overview, each collector trip and the map. Only Scheduled, accessible, own-collector requests are included; several trips require choosing one area/date. Native Google Maps gets up to9 destinations per part; external browser up to4. Long encoded addresses split below2000 URL characters. Every stop is retained in the parts dialog, which stays available on return. No false collection-complete mark: Opened only means the Maps launch succeeded. Native launch failure re-groups for the browser limit.

GoogleMapsLauncher uses a small MethodChannel in MainActivity to target com.google.android.apps.maps, restricted to HTTPS www.google.com/maps/ URLs, plus package visibility query. Existing home-picker and single-home directions use the same native-first launcher. No SDK/key, new plugin, billing, paid service or Firestore/rules change.

Verification:74 full Flutter tests passed, then23 map/routing/navigation tests passed after initial-camera refinement. Static analysis completed with no issues. Tests cover11 pins plus GPS/full returned path, selected-trip separation, all23 destinations retained in native/browser groups, URL length, missing-pin warning/cancel, native failure fallback, exact channel dispatch and101-point mocked road response sections. Do not claim live101-home testing.

Web main.dart.js generated22Nov22:18; release APK generated22Nov22:25,57,772,594 bytes, aapt confirms versionCode5/versionName1.0.0. The previous build process completed during an interrupted turn; its session output is no longer available, so the generated artifacts and APK metadata were inspected. Phone is currently disconnected: last observed installation remains+4. User has been asked asynchronously to reconnect for install-r; preserve auth/profile. Do not claim+5 installed until adb confirms it.

Google Maps URL-intent checks on the earlier connected phone returned Status ok, but the route UI was not reliably observed before the user switched apps. One screenshot inadvertently showed an unrelated app; that newly-created temporary screenshot was deleted, and no content is used or committed. For future phone screenshots, first verify Maps/WasteWise is foreground (dumpsys may use topResumedActivity rather than mResumedActivity). Xiaomi still blocks input injection; ask the user for an actual tap if needed, never bypass it. Real driven navigation and representative-user sessions remain unverified.

Keep verified development steps committed and pushed automatically with short plain-English messages, as requested by the user. Do not stage the unrelated untracked root PNG. One-off route generators under C:/Users/ADMIN/Documents/Codex have already run; never rerun them. Use git log/status for the authoritative final checkpoint.

## Next checks — 5 December

Local and GitHub `main` both pointed to `6a4364f` (`Add trip routes`) at the start of this checkpoint. The `1.0.0+5` release APK is still available. ADB listed no phone, and the owner said they would connect it later. The last observed installed build is `1.0.0+4`.

The [Android route checklist](docs/testing/TESTING_PLAN.md#android-route-checklist) specifies the sample trips, expected results and evidence to record for the whole-trip preview, Google Maps route parts, missing pins and outdoor GPS. Once the phone is connected, install with `adb install -r`, verify the package version, and run the checklist. Record the device results and representative-user sessions when they occur. Those observations remain pending.

### All-trip collector map

The owner requested one map for all pending trips, with road lines and automatic removal after collection. Version `1.0.0+6` displays separate OSRM previews for each pending trip. Blue identifies the trip used by **Start route**. Purple shows other trips. Native Google Maps opens externally using a Maps URL. Embedded Google Maps requires a billing-enabled Google Cloud project, so OpenStreetMap remains the in-app map.

The map uses the existing request stream. Only scheduled pickups appear, so collected or missed pickups disappear on update, and the trip leaves the map when its last scheduled pickup is finished. History stays available in the app. Road previews load sequentially and reuse other-trip geometry. GPS and routing pause when pickup details cover the map, and GPS resumes on return while preserving the camera view.

All 75 Flutter tests passed and static analysis found no issues. The tests include simulated request updates that remove finished routes and simulated GPS pause/resume when opening and closing details. They use sample coordinates and mocked road geometry. Android and web release builds passed. The APK is version code 6, version name 1.0.0. The phone remains deferred by the owner.

### Proposal review

The submitted proposal's core workflow is implemented across the four roles. The preliminary stack listed Firebase Cloud Storage. Optional photos are implemented as compact Firestore attachments, with photo persistence previously verified in a browser. The project's expansion adds free automatic planning, foreground collector GPS and road previews within the existing one-operator scope.

The outstanding proposal objective is representative-user evaluation. Use the existing observation sheet to record task completion, time, help needed and feedback for each role. Rehearse the Expo demo with separate sample accounts and data. The ten-record fixture should total 7.75 kg from two receipts. The latest native map and navigation checks remain pending separately.

Section 6 calls for comparison with existing tools. The [Eco Friends FAQ](https://www.ecofriends.lk/faq.html) describes requests by recyclable category and pickup-date notifications. WasteWise's demonstration should show its own operator workflow from area trip and collector assignment through missed-pickup rescheduling, centre receipt and measured-weight reporting. Use the published FAQ as evidence of the public-facing features it describes and the usability session for WasteWise task feedback.

### App completion before public launch

The owner confirmed that the intended outcome is a public release for real users. The owner then deferred choosing a distribution channel and asked to finish the app first. Keep the no-payment decision. The real collection operator, supported areas and public support contact still need confirmation before public pickup intake.

Residents enter their neighbourhood or town in the profile. The pickup form reuses the saved area and address, and automatic planning groups by the submitted area name. Resident Overview already supports new requests, active pickups, statuses and links to collection history and receipts. Collector routes and the all-trip map are staff tools. Individual home directions now appear for the assigned collector and coordinator. Residents can still add an optional home pin.

Added **Privacy and data** in resident registration and Settings, with current account, photo and map data practices. The public notice, contact and account deletion handling still need the operator's details. Production Android builds require a managed signing key. Local phone builds explicitly opt in to the existing debug signing identity with `WASTEWISE_LOCAL_SIGNING=true`. Use a clean device for first production-signed installation testing.

The local Firestore emulator passed 31 scenarios under `demo-wastewise`. The run used only local test data. Flutter verification passed 76 tests with clean analysis. The latest physical phone installation and representative-user evaluation are still pending.

### Collector base, home pins and app appearance

The collector can choose a base using the flag in the map. There is no fixed collection centre location yet. The base is saved on the device for that collector. The map shows assigned pending homes in a straight-line radius with choices of 10 km (default), 20 km, 50 km and All pickups. Older unpinned and out-of-radius pickups remain accessible through All pickups. The first navigation part starts at the base, and subsequent parts continue from device location. Start route includes the whole selected trip even when the map is filtered. Automatic assignment still uses area and date.

The resident request form requires a valid home pin, reuses a saved profile pin, and clears it if the address is edited. The resident can use current location and adjust it, or place the entrance manually. Existing address-only pickups retain directions. This changes the app form while retaining compatibility with the current Firestore records and rules.

The launcher and web icons now use the original WasteWise leaf and green theme. Pickup progress, the pin indicator and the receipt badge use short animations that respect the device's reduced-motion setting.

Version `1.0.0+7` passed 78 Flutter tests and static analysis is clean. Automated cases cover the 10, 20 and 50 km filters, the base as the first navigation origin, preserving later route parts, and clearing a resident's old pin after the address changes. The local Android APK and web builds passed. `aapt` confirmed version code 7 and the packaged icon matches the new source asset. The collector base and new home pin flow still need an actual Android check.

### Dashboard design and navigation

Version `1.0.0+8` refreshes the Resident, Coordinator, Collector and Centre staff Overview screens. The Resident card has a local WebP photo, and the staff cards use role accents and distinct icons. Existing controls and role permissions retain their behaviour. The short dashboard animation respects reduced motion. Android system Back reaches the active nested screen first. Dashboard tabs have a visible Back button and return to Overview.

Request cards are built as they come into view. Search still covers all loaded requests and retains its text when returning to the Requests tab. Connection read errors show an animated retry card, and sign-in and pickup-form errors appear inline. The Flutter suite passed 81 tests with clean static analysis, including nested Back, retry recovery and a 200-record request list. Four local visual previews passed and were reviewed. The Android test APK and web application built successfully with the dashboard photo bundled. The APK is version code 8, version name 1.0.0. Physical phone checks remain pending and the web application is awaiting hosting.

The dashboard photo was made with the built-in ImageGen tool and bundled as `assets/dashboard/resident-recycling.webp`. Generation prompt follows.

> Photorealistic natural editorial dashboard photo for a household recycling pickup app. Vertical 4:5 composition, a tidy contemporary Sri Lankan home entryway in midday light with an unbranded muted sage open crate holding clean clear plastic bottles, paper and folded cardboard, warm beige plaster and leafy plant shadows. Frame the recyclables and crate prominently in the center with breathing room. Tactile natural materials, subtle film texture, forest green and warm sand tones. No people, no text, no logos, no watermark.

### Environmental benefits and About WasteWise

Version `1.0.0+9` adds two screens under Settings. Environmental benefits explains natural resources, landfill diversion, energy use and production emissions in detail, with material-specific sections and a link to [EPA recycling guidance](https://www.epa.gov/recycle/recycling-basics-and-benefits). Examples are general environmental explanations. WasteWise does not calculate per-pickup sustainability figures.

About WasteWise keeps the product name prominent, with a small **Developed by NebulaBloom** credit beside the cloud-and-plant symbol from the owner-supplied logo. The owner confirmed the spelling **NebulaBloom** and requested the public contact `nebulabloom2k25@gmail.com`. The page credits S.T. Kavindu Prabashwara, shows **© 2026 NebulaBloom**, and links to the Flutter licence list. The original PNG is unchanged. The app uses `assets/brand/nebulabloom-logo.webp` and applies the symbol crop in the UI.

The environmental landscape was made with the built-in ImageGen tool and is bundled as `assets/environment/forest-river.webp`. Generation prompt follows.

> Photorealistic natural editorial photograph for a recycling app's environmental benefits page. Wide landscape frame, a winding blue-green river flowing through lush Sri Lankan lowland tropical forest, seen from above. Layered emerald canopies, soft late-afternoon light and gentle mist at the far edge, rich natural textures, restrained colour and strong visual depth. The river and trees should stay recognisable in a wide banner crop and in a tighter central crop. This is an evocative landscape, with no people, buildings, text, logos, or watermarks.

All 82 Flutter tests passed with clean static analysis. The narrow dark-mode Settings navigation test covers both pages and the exact company credit, year and email. Three rendered previews were visually inspected across mobile and desktop sizes. The local Android APK and web builds passed with both images bundled. The APK metadata reports version code 9 and version name 1.0.0. Physical phone checks remain pending.

Version `1.0.0+10` increases the About page logo image box from 44 to 56 logical pixels. The owner asked for a moderate increase, so the cropped mark stays beside the 12-pixel developer credit below the WasteWise heading. Six Settings and Welcome tests and three visual preview checks passed, and static analysis was clean. The web preview and local Android APK were verified as build 10.

On 20 December 2026, the owner's Android phone was connected and authorized. `adb install -r` succeeded, preserving app data. Android reported version code 10, version name 1.0.0, and started WasteWise with a running process. After the owner unlocked the phone, the dark-mode Welcome screen and its Get started button were visually confirmed. The physical Android route and usability checks remain pending.

Later on 20 December 2026, the owner removed the former demo Authentication accounts and requested a new temporary Coordinator. The new demo account and Coordinator profile were created and verified. With the owner's confirmation, four orphaned profiles and their linked request, trip, plan, collector roster and event records were removed. A subsequent audit found zero requests, trips, plans and receipts. The owner then reported completing manual app testing. Individual device test observations and representative-user session results have yet to be recorded. The README now provides a shorter English project introduction, setup steps and a role-by-role demo sequence. The local test APK is available at `build/app/outputs/flutter-apk/app-release.apk`.

The verified Android test APK (1.0.0+10, 58,817,968 bytes) was uploaded to the private GitHub release v1.0.0-build10 on 20 December 2026. The uploaded asset size and SHA-256 digest matched the local APK. On 29 December 2026, the owner supplied the hosted web URL https://wastewise-hazel.vercel.app. README now links to the live web application and the APK without command-line setup steps. Developer setup remains documented in docs/FIREBASE_SETUP.md. Production signing, public distribution, service-area confirmation and representative-user evaluation remain pending.

On 29 December 2026, a polished English project report was prepared in PDF and Word formats. It includes the live Vercel link, private GitHub link, embedded app screenshots, role workflow, technical design, map and navigation explanation, testing evidence and launch next steps. The report is stored under `docs/WasteWise_Project_Report.pdf` and `docs/WasteWise_Project_Report.docx` and linked from README.
