# WasteWise development handover

Owner: S.T. Kavindu Prabashwara, 2022ICTS28. TICT3153 ICT Expo 5.0.
Authoritative folder: D:\NebulaBloom\wastewise. Flutter 3.41.7 / Dart 3.11.5.
Read AGENTS.md and README.md. Use English UI and existing green/mint Material 3 theme.

## Active user objective

The user has now explicitly expanded the work from incremental demos to finishing
the full app in the submitted proposal. Continue until the proposal workflow is
implemented and tested. The user also explicitly requires ongoing GitHub commits.
Do not stop after an authentication-only demo milestone.

Coordinator email confirmed by user: nebulabloom2k25@gmail.com.
Never ask for passwords in chat. Initial coordinator access must be provisioned
through trusted developer tools after the user registers; residents cannot grant roles.

## Proposal scope

Android app and Flutter web dashboard. Resident requests sorted plastic, paper,
cardboard, optional photo, saved address/location, preferred date. Coordinator
plans area trips, confirms date and assigns collector. Collector records collected
or missed; missed requests stay open for rescheduling. Centre staff (or coordinator)
record receipt and actual material weights. Provide summaries and traceable history.
One operator/centre/sample service area using academic sample accounts/data.
No actual collection partnership is required or claimed. No payments, live GPS,
automatic route optimisation, AI or sensors. Preferred dates are never confirmed
until the actual coordinator scheduling action.

## Verified authentication checkpoint

Firebase project wastewise-3607f, number 824913951773.
Web app 1:824913951773:web:cbf709ae5e26562001daf4. CLI sign-in completed by user.
Email/password provider enabled via firebase deploy --only auth.
Web startup, resident registration/sign-in/sign-out, session restoration, guest
practice and safe error states implemented. Auth forms preserve password whitespace.
20 Flutter tests passed. Auth-only web build passed; live Chrome verified signup,
refresh, sign-out, wrong-password rejection, login, guest mode and return to login
with zero page errors. Temporary test accounts were deleted.

Important fix: keep a stable root MaterialApp and keyed nested Navigators across
auth transitions. Replacing the whole MaterialApp caused detached focus errors
in Chrome. Auth state changes dispose previous account routes/store.

## Full workflow implementation currently in progress

- Firestore API enabled and default Standard database created in asia-south1.
- lib/models/collection.dart: profiles, roles, requests and trips.
- lib/data/collection_repository.dart: profile, query streams and transactional
  schedule/collect/missed/receipt operations with atomic audit events.
- lib/connected_app.dart and screens/connected_home.dart: profile gate, role-based
  dashboards, requests, trips, team roles and monthly weight summaries/CSV copy.
- screens/profile_editor.dart and cloud_request_screen.dart: saved profile,
  address/location, actual cloud request form, optional small inline photo.
- screens/collection_detail_screen.dart and workflow_dialogs.dart: live detail,
  history, scheduling, missed/reschedule, collection and measured receipt actions.
- firestore.rules: deny-by-default per-user/role access, controlled transitions,
  atomic audit and one-time receipt checks. Not yet emulator-tested or deployed.
- Signed-in main now uses ConnectedApp via ResidentAccess.signedInBuilder.
  The old in-memory resident demo is retained only for explicit guest practice.
- image_picker and url_launcher installed. Photos are limited to 200 KB and stored
  inline in Firestore rather than requiring Cloud Storage billing setup.
- Latest analysis of lib/test found no issues after automatic style fixes.
  Full workflow tests/live checks, Android setup/build and docs still need completion.

## Tooling and pending work

Firebase CLI 15.35.0 and FlutterFire CLI 1.5.0 under ignored work/tooling.
work/firebase.cmd and work/flutterfire.cmd wrappers exist.
Java 21 is available at D:\PC Softwares\Android studio\jbr\bin\java.exe.
Android SDK: C:\Users\ADMIN\AppData\Local\Android\sdk.
Android package: lk.wastewise.wastewise. Android Firebase configure attempt failed
fetching web SDK config before reaching Android; Android is not configured yet.
main.dart still has a non-web practice fallback until Android configuration is ready.
An npm install of firebase/@firebase/rules-unit-testing in ignored work/qa is in
progress. Need emulator role/rules tests before deploying actual Firestore rules.

GitHub: folder initially had no .git and no remote. Existing global Git identity
is kavinduprabshwara / kpajithchandra@gmail.com. GCM GitHub account listing is empty;
sign-in will be needed. Create local commits and connect a private WasteWise repo.
Use actual user/account auth; never expose tokens or fabricate a remote URL.

Next: finish rules tests, live full-role browser flow, initial coordinator bootstrap,
Android Firebase/build, profile-update navigation refresh, password reset and docs.
Commit verified checkpoints and push after GitHub sign-in. Do not claim completion
until the full connected workflow has passed verification.
