# TapIn

QR-code attendance for classrooms. The teacher opens a session and shows a QR
code; students scan it from their own phones and get a timestamped
Present/Late record; the teacher watches the list fill up live and can correct a
record to Excused. Built with Flutter and Firebase for CC105.

- **App:** TapIn — Group 4
- **Members:** Mark Albert Mestiola (Flutter developer, QR and attendance screens),
  Sean Adante (Firebase setup — Auth and Firestore),
  John Mark Almoradie (UI/UX and testing),
  Carl Cedric Pensader (documentation and diagram)
- **Firebase features:** Authentication (email/password), Cloud Firestore,
  Remote Config. Cloud Messaging and Crashlytics are planned later; Analytics
  and Cloud Storage are skipped (see the documentation's feature-fit table).

## What is in the box

| Screen | Who | What it does |
| --- | --- | --- |
| Login / Register | both | Email + password; the role is chosen once at registration |
| My classes | teacher | Class list, add a class |
| Class detail | teacher | Start or resume a session, past sessions, summary per student |
| Live session | teacher | Rotating QR code, live attendance list, status correction, close session |
| TapIn home | student | Big scan button, recent records, totals |
| Scan | student | Camera, code validation, Present/Late result |
| My attendance | student | Full history, grouped by class |

## Setup

The project ships with **placeholder** Firebase configuration, so it compiles
before the real project exists. Three files are yours to replace.

1. Create a Firebase project at <https://console.firebase.google.com> named
   `TapIn`.

2. Add an Android app with package name `com.tapin.tapin`, then download
   `google-services.json` and put it at `android/app/google-services.json`
   (replacing the placeholder).

3. In the console:
   - **Authentication → Sign-in method → Email/Password: enable.**
   - **Firestore Database → Create database** (start in test mode, then deploy
     the rules below before the demo).
   - **Remote Config →** add two parameters:
     | Name | Type | Default |
     | --- | --- | --- |
     | `qr_valid_minutes` | Number | `5` |
     | `late_after_minutes` | Number | `15` |
     Publish the changes. (Or deploy the included template:
     `firebase deploy --only remoteconfig`.)

4. Connect Flutter to the project. From the project folder:

   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure        # pick the TapIn project, Android platform
   ```

   This rewrites `lib/firebase_options.dart` with the real values and writes
   `android/app/google-services.json` for you.

5. Deploy the security rules — test mode is open to everyone and expires in
   30 days:

   ```bash
   firebase login
   firebase use --add          # pick the TapIn project
   firebase deploy --only firestore:rules
   ```

6. Run it:

   ```bash
   flutter pub get
   flutter run                 # a real Android phone: the scan needs a camera
   ```

   Release APK:

   ```bash
   flutter build apk --release      # build/app/outputs/flutter-apk/app-release.apk
   ```

   The release build is signed with the debug key (`android/app/build.gradle`),
   which is fine for a class demo; a real release needs its own keystore, and
   that keystore must never be committed.

## How the attendance flow works

1. The teacher opens **Start session**. A `sessions` document is created with
   `isOpen: true`; any session left open on that class is closed first.
2. The teacher's screen shows a QR code whose payload is
   `{"v":1,"sid":…,"cid":…,"iat":…,"n":…}`, rebuilt every 10 seconds.
3. The student scans it. The app checks, in order: is this a TapIn payload, is
   the version supported, is the code younger than `qr_valid_minutes`, does the
   session exist, is it still open.
4. Present vs Late comes from `late_after_minutes` against the session start.
5. The record is written to `attendance/{sessionId}_{uid}`. The id makes a
   second scan impossible: it becomes an update, and the rules allow updates
   only for the teacher.
6. The teacher's list is a Firestore stream, so the new record appears without a
   refresh. Tapping a student lets the teacher set Present, Late or Excused.

## Remote Config

Two numbers the school can change without a new build:

| Key | Default | Effect |
| --- | --- | --- |
| `qr_valid_minutes` | 5 | How long a shown code stays valid |
| `late_after_minutes` | 15 | When a scan stops counting as Present |

The app caches them and falls back to the defaults when offline. Values are
clamped to 1–120 so a console typo cannot lock students out.

## Project structure and conventions

See [AGENTS.md](AGENTS.md) — it is the context file for AI agents working on
this repository, and it explains the layering, the data model, the QR payload
and the rules.

```
lib/core       constants, theme, validators, formatters
lib/models     plain data classes
lib/services   Firebase + QR logic (no widgets)
lib/state      ChangeNotifier state objects (provider)
lib/screens    auth, teacher, student
lib/widgets    shared visual pieces
test/          unit tests for the QR payload, validators and formatters
```

## Tests

```bash
flutter analyze     # clean
flutter test        # 21 tests: QR payload parsing/freshness, validators, formatters
```

The QR and cutoff logic is testable without a device because it lives in
services rather than in widgets — that is deliberate.

## Known limitations

- QR payloads are not cryptographically signed. A student cannot fake a scan
  from the app, but someone who reads this code could construct a payload for an
  open session. A signed payload (server function) is the fix, and it is listed
  as future work.
- Students are not enrolled in advance; a class shows whoever scanned.
- iOS is scaffolded but was not tested: `GoogleService-Info.plist` must be added
  before an iOS build.
