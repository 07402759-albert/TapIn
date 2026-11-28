import 'dart:convert';
import 'dart:math';

import '../core/constants.dart';
import '../models/session_model.dart';

/// What the teacher's QR code actually contains.
///
/// The payload is deliberately short and readable: a student's phone only needs
/// the session to look up, the moment the code was generated, and a nonce that
/// changes every few seconds so a screenshot goes stale.
class QrPayload {
  const QrPayload({
    required this.version,
    required this.sessionId,
    required this.classId,
    required this.issuedAt,
    required this.nonce,
  });

  final int version;
  final String sessionId;
  final String classId;
  final DateTime issuedAt;
  final String nonce;

  /// Error a student sees for a code this build cannot read.
  static const String unreadableMessage =
      'That is not a TapIn attendance code.';

  String encode() {
    return jsonEncode(<String, dynamic>{
      'v': version,
      'sid': sessionId,
      'cid': classId,
      'iat': issuedAt.millisecondsSinceEpoch,
      'n': nonce,
    });
  }

  /// Returns null when the text is not a TapIn payload at all.
  static QrPayload? tryParse(String raw) {
    final String text = raw.trim();
    if (!text.startsWith('{')) {
      return null;
    }
    try {
      final Object? decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final String? sessionId = decoded['sid'] as String?;
      final int? issuedAt = decoded['iat'] as int?;
      if (sessionId == null || sessionId.isEmpty || issuedAt == null) {
        return null;
      }
      return QrPayload(
        version: (decoded['v'] as int?) ?? 0,
        sessionId: sessionId,
        classId: (decoded['cid'] as String?) ?? '',
        issuedAt: DateTime.fromMillisecondsSinceEpoch(issuedAt),
        nonce: (decoded['n'] as String?) ?? '',
      );
    } on FormatException {
      return null;
    }
  }

  /// True while the code is still inside the validity window set in Remote
  /// Config.
  bool isFresh({required int validMinutes, DateTime? now}) {
    final DateTime reference = now ?? DateTime.now();
    final Duration age = reference.difference(issuedAt);
    if (age.isNegative) {
      // The student's clock is behind the teacher's; allow a small skew.
      return age > const Duration(minutes: -1);
    }
    return age <= Duration(minutes: validMinutes);
  }

  Duration ageAt(DateTime now) => now.difference(issuedAt);
}

/// Builds and parses the QR payload. Randomness is injected so the format can
/// be tested without a device.
class QrService {
  QrService({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  QrPayload buildFor(SessionModel session, {DateTime? now}) {
    return QrPayload(
      version: AppConstants.qrPayloadVersion,
      sessionId: session.id,
      classId: session.classId,
      issuedAt: now ?? DateTime.now(),
      nonce: _nonce(),
    );
  }

  String _nonce() {
    const String alphabet =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
    return List<String>.generate(
      8,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    ).join();
  }
}
