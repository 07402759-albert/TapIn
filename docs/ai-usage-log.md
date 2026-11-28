# AI usage log

Every entry: what the agent was asked, what it produced, and — where it applies —
what it got wrong and how the mistake was caught. The assignment requires at
least three entries that show a real problem the AI caused and the catch. The
first three below are from the first build session and are exactly that.

Tool: Spark, the team's AI agent in GenTeam. Sessions: 23 Nov 2026 (build), and whatever
follow-up sessions we run. Each entry names the problem, not just the feature, because
the rubric asks for the problems.

## 1. Built the whole QR + attendance core

Asked for: the Flutter screens for the teacher's QR code and the student's scan,
with Present/Late decided by Remote Config.

Produced: `lib/services/qr_service.dart`, `lib/services/attendance_service.dart`,
the scan screen and the live session screen.

Caught by us: the first version used `Color.withValues(alpha:)`, which only
exists in Flutter 3.27+. Our toolchain is 3.24.5, so `flutter analyze` failed
with "method not found". The agent had written the newer API from memory. Fixed
by replacing every call with `withOpacity`, and the lesson was written into
`AGENTS.md` (check the SDK version before using an API you "remember").

## 2. Remote Config wrapper that could not compile

Asked for: a service that fetches the two parameters with sensible defaults.

Produced: `remote_config_service.dart` with three defects at once —
`loadedAt: null as dynamic` on a non-nullable field, an `on Exception{catch (_)`
that is not valid Dart, and a `fetchTimeout` check on a settings object that has
not been loaded yet.

Caught by: `flutter analyze` (three errors, all in the same file). Rewritten by
hand with a nullable `loadedAt`, a plain `try/catch`, and the settings applied
before the fetch. This is the clearest example of an agent producing
plausible-looking code that has never been compiled.

## 3. A duplicate-scan guard that would have let students overwrite themselves

Asked for: make sure a student cannot scan twice for the same session.

Produced: a comment claiming `.create()` was used "so the second write fails",
next to code that actually called `.set()` — and which caught an
`already-exists` error code that Firestore never throws for that call. The
comment and the code disagreed, and the "guard" was a no-op.

Caught by us while reviewing the scan path against the rules: because the
document id is `{sessionId}_{uid}`, a repeat `set()` is an *update*, and our
rules deny updates to students — so the student would have received a
permission error, not the friendly "already recorded" message the code intended.
Fixed by catching `permission-denied` and then checking whether the record
exists (a read the student is allowed), so a repeat scan now says "You already
scanned in for this class". Verified by the demo step in
`docs/demo-script.md` §4.

## 4. State layer scaffolding

Asked for: a provider-based state layer for the class list.

Produced: a `ClassListState` that used `typedef ClassModelAlias = dynamic` to
avoid importing the model, plus a `List<dynamic>` that was never used.

Caught by: `flutter analyze` warnings about unused fields, and by reading it —
the typedef defeated the point of having a typed layer. Rewritten with the real
`ClassModel` import.

## 5. Navigation with typed arguments

Asked for: named routes for every screen.

Produced: named routes that read `settings.arguments` and cast it, plus a
`_badArguments` fallback screen.

Caught by us: the fallback was unreachable in practice (every push passed the
right model) and the cast would have thrown at runtime instead of at compile
time. Replaced with direct `MaterialPageRoute` pushes carrying the typed model,
while screens that need no data keep named routes.

## 6. Tests for the QR payload

Asked for: tests that do not need a phone or an emulator.

Produced: `test/qr_payload_test.dart` (round-trip, malformed input, freshness
window, clock skew, nonce uniqueness) and `test/validators_test.dart`
(21 tests total).

Caught by us: the first version built a stand-in "session" object with an
untyped helper, which would not have type-checked against `QrService`. Replaced
with a real `SessionModel` so the test exercises the same type the app does.

## What we did not let it do

- It never saw the Firebase console: project creation, `google-services.json`
  and the Remote Config parameters were done by us (Sean), and the log entry for
  that is in the documentation.
- It never chose the feature-fit table (what to Integrate / Later / Skip): those
  decisions are ours and the trade-offs are argued in the documentation.
