import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/attendance_record.dart';
import '../services/attendance_service.dart';

/// The student side of a scan: one scan at a time, with the result kept until
/// the student dismisses it.
class ScanState extends ChangeNotifier {
  ScanState({
    required AppUser student,
    required int qrValidMinutes,
    required int lateAfterMinutes,
    AttendanceService? service,
  })  : _student = student,
        _qrValidMinutes = qrValidMinutes,
        _lateAfterMinutes = lateAfterMinutes,
        _service = service ?? AttendanceService();

  final AppUser _student;
  final int _qrValidMinutes;
  final int _lateAfterMinutes;
  final AttendanceService _service;

  bool _processing = false;
  ScanResult? _result;

  bool get processing => _processing;
  ScanResult? get result => _result;
  bool get hasResult => _result != null;

  /// Called with the raw QR text. Ignores a second scan while the first is
  /// still saving, which happens easily when the camera sees the code twice.
  Future<void> submit(String rawValue) async {
    if (_processing) {
      return;
    }
    _processing = true;
    _result = null;
    notifyListeners();

    ScanResult result;
    try {
      result = await _service.markFromQr(
        rawValue: rawValue,
        student: _student,
        qrValidMinutes: _qrValidMinutes,
        lateAfterMinutes: _lateAfterMinutes,
      );
    } catch (_) {
      // Anything unexpected must still end in a result, otherwise the scan
      // screen keeps its camera stopped with no way forward.
      result = const ScanResult(
        outcome: ScanOutcome.failed,
        message: 'Something went wrong while saving. Try scanning again.',
      );
    }

    _result = result;
    _processing = false;
    notifyListeners();
  }

  void reset() {
    if (_result == null) {
      return;
    }
    _result = null;
    notifyListeners();
  }
}

/// A student's own attendance history, streamed so a fresh scan appears without
/// leaving the screen.
class StudentHistoryState extends ChangeNotifier {
  StudentHistoryState({
    required AppUser student,
    AttendanceService? service,
  }) : _service = service ?? AttendanceService() {
    _subscription = _service.studentAttendance(student.uid).listen(
      (List<AttendanceRecord> value) {
        _records
          ..clear()
          ..addAll(value);
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _loading = false;
        _error = 'Could not load your attendance history. $error';
        notifyListeners();
      },
    );
  }

  final AttendanceService _service;
  StreamSubscription<List<AttendanceRecord>>? _subscription;

  final List<AttendanceRecord> _records = <AttendanceRecord>[];
  bool _loading = true;
  String? _error;

  List<AttendanceRecord> get records =>
      List<AttendanceRecord>.unmodifiable(_records);
  bool get loading => _loading;
  String? get error => _error;
  bool get isEmpty => !_loading && _records.isEmpty;

  int get presentCount => _records
      .where((AttendanceRecord r) => r.status == AttendanceStatus.present)
      .length;
  int get lateCount => _records
      .where((AttendanceRecord r) => r.status == AttendanceStatus.late)
      .length;
  int get excusedCount => _records
      .where((AttendanceRecord r) => r.status == AttendanceStatus.excused)
      .length;

  /// Records grouped by class, in the order the classes were last attended.
  Map<String, List<AttendanceRecord>> get byClass {
    final Map<String, List<AttendanceRecord>> grouped =
        <String, List<AttendanceRecord>>{};
    for (final AttendanceRecord record in _records) {
      grouped
          .putIfAbsent(record.className, () => <AttendanceRecord>[])
          .add(record);
    }
    return grouped;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
