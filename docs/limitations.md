# Known limitations

Written for the demo: these are the honest answers when a panelist asks "what
does not work yet, and why".

1. **The QR payload is not signed.** The payload is JSON with the session id, a
   timestamp and a nonce. A student cannot fake a scan *through the app* — the
   app only writes the caller's own record and the rules check that the session
   is open — but someone who reads `lib/services/qr_service.dart` could build a
   payload for an open session from a laptop and scan it from a photo. The fix is
   a server-side signature (a Cloud Function producing an HMAC over the payload,
   with the key only on the server), which needs the Blaze plan, so it is listed
   as future work rather than half-built.

2. **No student enrolment.** A class does not have a roster, so "absent" is
   defined as "no record for that session" rather than "a student on the list who
   did not scan". The summary counts who scanned; it cannot tell you who was
   expected. A roster (`classes/{id}/members`) is the next schema change.

3. **Device clocks decide Present vs Late.** The student's phone compares its own
   clock against the session's start time. A phone set 20 minutes fast could mark
   itself Late; one set slow could look Present. Server timestamps would fix the
   comparison but introduce a null window right after a session is created, which
   the scan path cannot tolerate. A small clock skew (up to a minute) is
   tolerated on purpose.

4. **Remote Config changes are cached.** After editing `qr_valid_minutes` in the
   console, the app can take up to a minute (the `minimumFetchInterval` in
   `RemoteConfigService`) plus a reload to pick the new value up. In the demo,
   change the parameter, then pull-to-refresh or restart the app if the new
   number is needed immediately.

5. **One open session per class.** Starting a new session closes any session left
   open on that class, so a teacher who forgets to close one cannot end up with
   two valid QR codes. The trade-off is that two sections cannot share one class
   document at the same time.

6. **The camera needs a real phone.** An Android emulator with a virtual scene
   camera can scan, but the reliable demo path is two physical phones (or one
   phone plus the emulator showing the QR on screen).

7. **iOS is scaffolded, not tested.** `flutter build ios` needs a Mac, a signing
   profile and `GoogleService-Info.plist`; none of that was in scope for the
   APK deliverable.

8. **Firestore rules cost extra reads.** The rules look up the caller's role and
   the session on every write (`get()` inside a rule is a billed read). That is
   the price of never trusting a role sent by the client. For a class-sized app
   it is negligible; for a school-wide deployment the role would move into a
   custom Auth claim, which removes both lookups.
