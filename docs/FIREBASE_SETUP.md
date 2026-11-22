# Milestone 2 — Firebase, one step at a time

Start with Chrome web. Keep the existing English UI and resident workflow.
Firebase is for this academic prototype; saving a request will not book a real
pickup or contact a collector.

## Confirmed project

The user supplied the Firebase Console project details on 11 November 2026:

- Display name: `WasteWise`
- Project ID: `wastewise-3607f`
- Project number: `824913951773`

The ID identifies the intended project. It does not by itself provide the web
app ID or its generated client configuration. Those values must come from
Firebase/FlutterFire after account authorization. Connection, authentication and
cloud persistence remain unverified until the following steps complete.

Local setup tool wrappers are in `work/`, which is excluded from version control.
Once installed, `work/firebase.cmd` runs the Firebase CLI and
`work/flutterfire.cmd` runs FlutterFire. Account authorization is completed by
the user in their own browser.

## Step 1 — Prepare the app and create your project

The Flutter dependencies are added:

| Package | Purpose |
| --- | --- |
| `firebase_core` | Initialize the connection to your Firebase project. |
| `firebase_auth` | Create resident accounts and sign in with email/password. |
| `cloud_firestore` | Save resident profiles and pickup requests. |

Adding these packages alone does not connect the app to Firebase. The current
app still runs in practice mode and stores requests only for the session.

Create the project in your own Google account:

1. Open the [Firebase console](https://console.firebase.google.com/).
2. Choose the option to create a project. Use `WasteWise` as the display name.
3. Review the generated **Project ID** before creating the project. Firebase
   requires a unique ID, so use the actual ID shown in your console.
4. Google Analytics is optional for this milestone; it is not needed by the
   planned login or request-saving features.
5. Finish creating the project and open its overview.
6. Record the **Project ID** from Project settings > General. This is the value
   needed for the next step. Do not share passwords, login tokens or private
   service-account keys.

Checkpoint: the project exists in the console. The Flutter app is still the
working milestone 1 app. No authentication or cloud writes are claimed yet.

## Step 2 — Register and connect the web app

Do this after Step 1, using the actual Project ID. Follow the official
[Flutter setup instructions](https://firebase.google.com/docs/flutter/setup)
to install the Firebase CLI and FlutterFire CLI, sign in with `firebase login`,
then run `flutterfire configure` from the WasteWise folder. Select your project
and **web** as the first platform.

FlutterFire generates `lib/firebase_options.dart`. Use that generated file;
do not make up project IDs, API keys or app IDs. The Firebase client configuration
identifies the project; Firestore security rules protect the data. Never add an
Admin SDK service-account key to the Flutter app.

Next implementation: initialize Firebase before `runApp`, keeping the existing
practice experience independently usable. Verify the connection in Chrome before
moving to login. Android registration/configuration can follow later.

## Step 3 — Add resident login

Enable **Email/Password** in Firebase Authentication. Then implement and test:

- Registration, sign-in, sign-out and restoration of an existing session.
- Input validation, loading states and understandable failure messages.
- A resident profile associated with the authenticated Firebase user ID.
- No user-selectable coordinator, collector or centre-staff privileges.

Passwords go to Firebase Authentication, never into Firestore profile documents.
See the official [Flutter password authentication guide](https://firebase.google.com/docs/auth/flutter/password-auth).

## Step 4 — Save each resident's requests securely

Create Cloud Firestore with restricted access, then write and test security rules
before enabling app writes. Do not use public test-mode rules for resident data.
See [getting started with Firestore rules](https://firebase.google.com/docs/firestore/security/get-started).

Implement one resident's profile and request access at a time:

- Bind every saved request to the signed-in user's ID.
- Allow residents to read only their own profile and pickup requests.
- Prevent residents from assigning themselves staff roles or changing statuses.
- Save new requests as `Requested`; the preferred date stays a preference.
- Show success only after the write succeeds, and show failures with a retry path.
- Handle loading and errors when reading saved requests.
- Clear the previous resident's data on sign-out/account changes.

Checkpoint: register two sample residents, save a request as the first, refresh
and sign back in to verify persistence, then verify the second resident cannot
read or modify the first resident's data. Test access rules with the Firebase
Emulator Suite as well as the normal Flutter checks.

## Checks after each code step

```powershell
flutter analyze
flutter test
flutter build web
```

Staff scheduling, collector assignments and centre receipts remain later
milestones. Do not migrate practice requests into a real account automatically.
