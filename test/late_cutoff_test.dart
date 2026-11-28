import 'package:flutter_test/flutter_test.dart';
import 'package:tapin/models/attendance_record.dart';
import 'package:tapin/services/attendance_service.dart';

void main() {
  group('AttendanceService.statusFor', () {
    final DateTime start = DateTime(2026, 11, 24, 8);

    AttendanceStatus at(Duration after) => AttendanceService.statusFor(
          startedAt: start,
          scannedAt: start.add(after),
          lateAfterMinutes: 15,
        );

    test('is Present inside the cutoff', () {
      expect(at(const Duration(minutes: 3)), AttendanceStatus.present);
    });

    test('is Present exactly at the cutoff', () {
      expect(at(const Duration(minutes: 15)), AttendanceStatus.present);
    });

    test('is Late as soon as the cutoff has passed, not a minute later', () {
      expect(
        at(const Duration(minutes: 15, seconds: 30)),
        AttendanceStatus.late,
      );
    });
  });
}
