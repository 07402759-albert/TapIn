# Git and submission

The assignment asks for a GitHub repo where **every member commits under their
own account**. That requirement cannot be satisfied by one person pushing
everything: the commit history is the evidence. Here is the split that keeps each
member's part real and reviewable.

## One-time setup (whichever member owns the repo)

```bash
cd tapin
git init -b main
git add .
git commit -m "chore: project skeleton, Firebase wiring and theme"
```

Create the repository on GitHub (private is fine, add the instructor as a
collaborator), then:

```bash
git remote add origin https://github.com/<owner>/tapin.git
git push -u origin main
```

Each other member:

```bash
git clone https://github.com/<owner>/tapin.git
cd tapin
flutter pub get
# make sure your own git identity is set:
git config user.name "Your Name"
git config user.email "you@school.edu.ph"
```

## Suggested split (matches the roles in the plan)

| Member | Owns | Suggested commits |
| --- | --- | --- |
| Sean Adante | Firebase setup | `lib/services/auth_service.dart`, `lib/services/firestore_service.dart`, `lib/services/remote_config_service.dart`, `lib/state/auth_state.dart`, `lib/state/settings_state.dart`, `firestore.rules` |
| Mark Albert Mestiola | Flutter, QR and attendance | `lib/services/qr_service.dart`, `lib/services/attendance_service.dart`, `lib/screens/teacher/live_session_screen.dart`, `lib/screens/student/scan_screen.dart`, `lib/state/session_state.dart` |
| John Mark Almoradie | UI/UX and testing | `lib/core/theme.dart`, `lib/widgets/*`, `lib/screens/auth/*`, `lib/screens/student/student_home_screen.dart`, `test/*` |
| Carl Cedric Pensader | Documentation and diagram | `AGENTS.md`, `README.md`, `docs/*`, the documentation PDF and the architecture diagram |

Commit small and often, and let the commit message say what changed and why:

```
feat(scan): reject QR payloads older than the Remote Config window
fix(rules): allow the student to read their own attendance row
docs: add the demo script and the limitations slide
```

## Submission checklist

- [ ] Repository link — every member has commits
- [ ] Release APK uploaded (or attached in the submission system)
- [ ] `CC105_GroupName_Documentation.pdf` — Times New Roman 12, tables single-spaced, sections in template order
- [ ] Documentation cover: app name, group name, members and roles
- [ ] Test Log and AI Usage Log filled in (see `docs/test-log.md`, `docs/ai-usage-log.md`)
- [ ] Integrations table (Firebase) included
- [ ] Live demo rehearsed twice with `docs/demo-script.md`

## Before pushing, check that no secret is staged

```bash
git status --short
git grep -nE "(AIza[0-9A-Za-z_-]{20,}|-----BEGIN|private_key)" -- . ':!pubspec.lock'
```

The two Firebase config files in this repository are placeholders on purpose.
After `flutterfire configure` they hold your project's *client* identifiers,
which Firebase treats as public — that is normal and safe to commit. Service
account JSON, keystore files and `key.properties` are git-ignored and must never
be committed.
