# Requirement → where it is satisfied

Use this before submitting, and when a panelist asks "where is X?".

## From the instructions

| Requirement | Where |
| --- | --- |
| Complete Flutter mobile app | `tapin/` — 7 screens, both roles |
| Atomic structure | `lib/core`, `models`, `services`, `state`, `screens`, `widgets`; one responsibility per file, no file over ~350 lines |
| Multiple screens with navigation | Login → role home → class → session → scan → history; named routes in `app.dart` for data-free screens, typed `MaterialPageRoute` for the rest |
| Clear state management layer | `lib/state/*` — five `ChangeNotifier`s over `provider`; screens never touch Firebase (see `AGENTS.md` §Architecture) |
| Every member commits under their own account | *Team step:* the repo must be pushed with each member's own GitHub account. The project is delivered as a folder + git instructions so nothing is attributed to one person by accident |
| Context file (AGENTS.md / CLAUDE.md) | `tapin/AGENTS.md` |
| Release build: APK | `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk` (see build notes below) |
| Documentation PDF | Assembled from `docs/` + the template — see the checklist at the end |
| Live demo, every member presents | `docs/demo-script.md` §1–§8, each part assigned |

## Firebase (Integrate 3)

| Feature | Evidence in the code | Console step |
| --- | --- | --- |
| Authentication | `services/auth_service.dart`, `state/auth_state.dart`, login + register screens | Enable Email/Password |
| Cloud Firestore | `services/firestore_service.dart`, `services/attendance_service.dart`, all streams | Create database + deploy `firestore.rules` |
| Remote Config | `services/remote_config_service.dart`, `state/settings_state.dart`, used by the session and scan screens | Two parameters, defaults 5 and 15 |

Later: Cloud Messaging, Crashlytics. Skip: Analytics, Cloud Storage. Reasoning is
in the implementation plan (Part 2) and must stay consistent with it.

## Security rules

`firestore.rules` — role from `users/{uid}`, teacher-owned classes, open-session
check on the scan path, teacher-only correction. Deploy with
`firebase deploy --only firestore:rules`.

## Tests and quality

- `flutter analyze` → clean (0 issues)
- `flutter test` → 21 passing unit tests (QR payload, freshness, clock skew, validators, formatters)
- Business logic outside widgets is what makes those tests possible — worth saying
  out loud in the demo.

## Build notes

The release APK builds once `android/app/google-services.json` is a real file
from your Firebase project. With the committed placeholder the build succeeds
but sign-in fails with "API key not valid", which is the expected placeholder
behaviour.

```bash
flutter build apk --release
# outputs: build/app/outputs/flutter-apk/app-release.apk
```

The release build uses the debug signing key (`android/app/build.gradle`). That
is acceptable for a class demo; a store release would need its own keystore,
which is git-ignored on purpose.

## Documentation PDF — checklist

Filename: `CC105_GroupName_Documentation.pdf`, Times New Roman 12, tables
single-spaced, sections in the template's order:

- [ ] Cover — app name, group name, members and roles
- [ ] Problem Statement — one paragraph
- [ ] Test Log — what was tested, what happened, what was fixed (start from
      `docs/ai-usage-log.md` §1–§6 and `docs/limitations.md`; a manual test pass
      table belongs here too)
- [ ] AI Usage Log — at least 3 entries with a real problem the AI caused and
      how it was caught: `docs/ai-usage-log.md` already has six
- [ ] Integrations — the Firebase feature-fit table, only because features were added
- [ ] Optional add-on — Firebase is the add-on; justify it with the same table
