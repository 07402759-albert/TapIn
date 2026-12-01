/// App-wide constants: Firestore collection names, Remote Config keys and the
/// defaults the app falls back to when nothing has been fetched yet.
///
/// Everything the app and Firestore rules must agree on lives here, so a typo
/// can only happen once.
class AppConstants {
  const AppConstants._();

  static const String appName = 'TapIn';
  static const String appTagline = 'Scan in. Attendance done.';

  // --- Firestore collections ------------------------------------------------
  static const String usersCollection = 'users';
  static const String classesCollection = 'classes';
  static const String sessionsCollection = 'sessions';
  static const String attendanceCollection = 'attendance';
  static const String classStudentsSubcollection = 'students';

  // --- Remote Config keys ---------------------------------------------------
  // The defaults below are used before the first successful fetch and when the
  // device is offline, which is the normal case in a classroom.
  static const String rcQrValidMinutesKey = 'qr_valid_minutes';
  static const int rcQrValidMinutesDefault = 5;

  static const String rcLateAfterMinutesKey = 'late_after_minutes';
  static const int rcLateAfterMinutesDefault = 15;

  /// How often the teacher's QR code is regenerated. A screenshot of the code
  /// stops working once this window passes, even when the QR validity is long.
  static const int qrRefreshSeconds = 10;

  /// QR payload version. An older build rejects a newer payload with a clear
  /// message instead of guessing.
  static const int qrPayloadVersion = 1;

  /// Minimum password length accepted by the register screen. Firebase Auth
  /// itself requires six characters.
  static const int minPasswordLength = 6;
}
