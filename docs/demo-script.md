# Demo script — 10 minutes

Two phones (or one phone + emulator) and one laptop showing the Firebase
console. Roles for the presentation are in brackets.

## Before the panel walks in (5 minutes, offline-safe)

- [ ] `flutter build apk --release` already installed on both phones
- [ ] Internet on both phones (classroom Wi-Fi is the risky part)
- [ ] Two accounts ready: `teacher@school.edu.ph` and `student@school.edu.ph`
- [ ] One class created, no open sessions
- [ ] Firebase console open on these tabs: Firestore → `attendance`,
      Remote Config
- [ ] The rules deployed (`firebase deploy --only firestore:rules`)

## 1. The problem (1 min) — [Carl]

Attendance is still called by name, and a paper sheet is easy to fake and slow to
summarise. TapIn turns the teacher's phone into the sheet: one code, one scan,
one timestamp, tied to a real account.

## 2. Sign in and the role split (1 min) — [John Mark]

Teacher phone: log in → **My classes**. Student phone: log in → **TapIn home**.
Point out that the role is read from Firestore, not chosen per session, so a
student cannot open the teacher screens by mistake.

## 3. Create a class and start a session (2 min) — [Mark]

**New class** → name + section → save. Open the class → **Start session**. The QR
appears. *Say the two things to notice:* the code says "New code in 10s" and the
nonce changes every 10 seconds, so a screenshot from a classmate dies quickly.

## 4. Scan (2 min) — [Sean, on the student phone]

Scan the code. **You are in** with a green check. Then scan the same code again:
**Already recorded** — the document id `{sessionId}_{uid}` makes the second write
an update, and the rules allow updates only for the teacher.

Then the expiry demo: wait for the teacher's code to rotate, and scan a
screenshot of the previous one → **That code expired**. This is the rubric's
"QR that is only valid for a short time" made visible.

## 5. Live list and the correction (1 min) — [Mark]

The teacher's list shows the student's name and timestamp without a refresh —
that is a Firestore stream, not polling. Tap the student → **Excused** → the chip
turns grey and the summary changes.

## 6. Remote Config (1 min) — [Sean]

In the console, change `late_after_minutes` from 15 to 0. Publish. Restart the
student app (or wait for the fetch interval). Scan again in a new session →
**you are late**, amber. Change it back. This is the point of Remote Config: the
rule changed without rebuilding the APK.

## 7. History and summary (1 min) — [Carl/John Mark]

Student → **My attendance**: records grouped by class with Present/Late/Excused
totals. Teacher → class → **Summary by student**: columns P/L/E per student
across all sessions.

## 8. Close (1 min)

**Close** the session → students can no longer scan (**Attendance is closed**).
Then the honest slide (`docs/limitations.md`): unsigned QR payload, no roster,
device clocks. If asked "how would you fix it", answer with the Cloud Function
HMAC and a `classes/{id}/members` subcollection.

## Questions to be ready for

- *Why not just GPS or a fingerprint?* GPS says where, not whether the person is
  the student; a fingerprint reader in every room is hardware nobody has.
- *What stops one student scanning for a friend?* Both students would need to be
  signed into the same account, and the record is written against that account.
  Scanning for a friend in TapIn is signing in as the friend.
- *Why the nonce if the timestamp already expires?* The nonce makes each code
  visually different, so a stale screenshot is obvious on screen, and it keeps
  the payload from being a constant that a proxy could cache.
- *Why sort in Dart instead of orderBy?* A `where` + `orderBy` on different
  fields needs a composite index; three small lists were not worth three indexes.
- *Why does the scan screen read Remote Config only once?* It is a two-second
  interaction; a fetch mid-scan only adds latency. The value is read when the
  screen opens.
