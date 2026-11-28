import 'package:flutter_test/flutter_test.dart';
import 'package:tapin/models/session_model.dart';
import 'package:tapin/services/qr_service.dart';

void main() {
  group('QrPayload', () {
    test('round-trips through encode and parse', () {
      final QrPayload original = QrPayload(
        version: 1,
        sessionId: 'session-123',
        classId: 'class-9',
        issuedAt: DateTime.fromMillisecondsSinceEpoch(1763877600000),
        nonce: 'Ab3dEf7h',
      );

      final QrPayload? parsed = QrPayload.tryParse(original.encode());

      expect(parsed, isNotNull);
      expect(parsed!.sessionId, 'session-123');
      expect(parsed.classId, 'class-9');
      expect(parsed.nonce, 'Ab3dEf7h');
      expect(parsed.issuedAt, original.issuedAt);
    });

    test('rejects text that is not JSON', () {
      expect(QrPayload.tryParse('https://example.com'), isNull);
      expect(QrPayload.tryParse(''), isNull);
    });

    test('rejects JSON without a session id', () {
      expect(QrPayload.tryParse('{"v":1,"iat":1763877600000}'), isNull);
    });

    test('rejects JSON without a timestamp', () {
      expect(QrPayload.tryParse('{"v":1,"sid":"session-123"}'), isNull);
    });

    test('treats a code inside the window as fresh', () {
      final DateTime now = DateTime(2026, 11, 23, 23, 5);
      final QrPayload payload = QrPayload(
        version: 1,
        sessionId: 's',
        classId: 'c',
        issuedAt: now.subtract(const Duration(minutes: 4)),
        nonce: 'n',
      );

      expect(payload.isFresh(validMinutes: 5, now: now), isTrue);
    });

    test('treats a code past the window as expired', () {
      final DateTime now = DateTime(2026, 11, 23, 23, 5);
      final QrPayload payload = QrPayload(
        version: 1,
        sessionId: 's',
        classId: 'c',
        issuedAt: now.subtract(const Duration(minutes: 6)),
        nonce: 'n',
      );

      expect(payload.isFresh(validMinutes: 5, now: now), isFalse);
    });

    test('allows a phone whose clock is slightly behind', () {
      final DateTime now = DateTime(2026, 11, 23, 23, 5);
      final QrPayload payload = QrPayload(
        version: 1,
        sessionId: 's',
        classId: 'c',
        issuedAt: now.add(const Duration(seconds: 20)),
        nonce: 'n',
      );

      expect(payload.isFresh(validMinutes: 5, now: now), isTrue);
    });

    test('rejects a phone whose clock is far ahead, not behind', () {
      final DateTime now = DateTime(2026, 11, 23, 23, 5);
      final QrPayload payload = QrPayload(
        version: 1,
        sessionId: 's',
        classId: 'c',
        issuedAt: now.add(const Duration(minutes: 5)),
        nonce: 'n',
      );

      expect(payload.isFresh(validMinutes: 5, now: now), isFalse);
    });
  });

  group('QrService', () {
    test('builds a payload for the session it is given', () {
      final QrService service = QrService();
      final DateTime now = DateTime(2026, 11, 23, 23, 5);

      final QrPayload payload = service.buildFor(
        _session(id: 'session-1', classId: 'class-1'),
        now: now,
      );

      expect(payload.sessionId, 'session-1');
      expect(payload.classId, 'class-1');
      expect(payload.version, 1);
      expect(payload.issuedAt, now);
      expect(payload.nonce.length, 8);
    });

    test('uses a new nonce each time, so a screenshot goes stale', () {
      final QrService service = QrService();
      final DateTime now = DateTime(2026, 11, 23, 23, 5);
      final String first = service.buildFor(_session(), now: now).nonce;
      final String second = service.buildFor(_session(), now: now).nonce;

      expect(first, isNot(second));
    });
  });
}

/// A session with only the fields the QR payload reads. Built directly rather
/// than from Firestore so these tests need no emulator.
SessionModel _session(
    {String id = 's', String classId = 'c', DateTime? startedAt}) {
  return SessionModel(
    id: id,
    classId: classId,
    className: 'BSIT 3-A · Mobile Development',
    teacherId: 'teacher-1',
    startedAt: startedAt ?? DateTime(2026, 11, 23, 23),
    isOpen: true,
  );
}
