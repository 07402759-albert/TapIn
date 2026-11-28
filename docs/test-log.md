# Test log

What was tested, what happened, and what was fixed. Keep this table updated as
the team tests on real phones — a panelist will ask for at least one thing that
broke and what changed because of it.

## Automated (run on every change)

| When | What | Result | Action |
| --- | --- | --- | --- |
| 23 Nov 2026 | `flutter analyze` | 5 errors, then 15 → 0 | Fixed the Flutter 3.24 API misuse (`withValues`), const misuse and a missing import; analyzer is now clean |
| 23 Nov 2026 | `flutter test` | 21 tests, all passing | QR payload round-trip, malformed payloads, freshness window, clock skew, nonce uniqueness, validators, formatters |
| 23 Nov 2026 | `flutter build apk --release` | Success — 68.0 MB APK | First build also needed Build-Tools 33.0.1, auto-installed by Gradle; no code change |

## Manual (device) — still to confirm on two physical phones

| # | Step | Expected | Result |
| --- | --- | --- | --- |
| 1 | Register a teacher, a second device registers a student | Two accounts, correct home screens | |
| 2 | Teacher creates a class | Appears in the list without a refresh | |
| 3 | Teacher starts a session | QR appears, "New code in 10s", counter reaching 0 | |
| 4 | Student scans the live code | Green "You are in", record appears in the teacher's list within a second | |
| 5 | Student scans the same code again | Amber "Already recorded", not a crash and not a second row | |
| 6 | Student scans a screenshot taken 30 s earlier | "That code expired" | |
| 7 | Teacher taps a student → Excused | Chip turns grey, Present count drops, summary follows | |
| 8 | Teacher closes the session, student scans | "Attendance is closed" | |
| 9 | Set `late_after_minutes` to 0 in the console, publish, restart the student app, scan a new session | Amber "Recorded — you are late" | |
| 10 | Student pulls to refresh history | Records grouped by class with totals | |
| 11 | Sign out and sign in as the other role | Correct home screen, no stale data | |
| 12 | Turn airplane mode on, then scan | "No connection to the server. Check your internet." — no crash, no silent failure | |

## Bugs found while building (worth telling the panel)

1. **A duplicate-scan guard that did nothing.** `AttendanceService` called
   `set()` but caught `already-exists`, an error Firestore does not throw for
   that call. The student would have seen a permission error instead of
   "already recorded". Fixed by catching `permission-denied` and confirming the
   record exists. Covered by demo step 5.
2. **A Remote Config wrapper that could not compile.** A non-nullable
   `loadedAt: null`, invalid `on Exception{catch (_)` syntax and a settings
   check before the settings existed — three errors in one file, all caught by
   the analyzer.
3. **A newer Flutter API on an older SDK.** `Color.withValues(alpha:)` needs
   Flutter 3.27+; the project is on 3.24.5. Replaced with `withOpacity`.
4. **A state layer that erased its own types.** `typedef ClassModelAlias =
   dynamic` was used to avoid an import, defeating the point of a typed state
   layer. Replaced with the real `ClassModel`.
