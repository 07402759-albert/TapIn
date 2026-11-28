import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/attendance_record.dart';
import '../models/session_model.dart';
import '../services/attendance_service.dart';
import '../services/firestore_service.dart';

/// The teacher's live session screen: the QR code, the list that fills up as
/// students scan, and the Excused correction.
class SessionState extends ChangeNotifier {
  SessionState({
    required SessionModel session,
    FirestoreService? firestore,
    AttendanceService? attendance,
  })  : _session = session,
        _firestore = firestore ?? FirestoreService(),
        _attendance = attendance ?? AttendanceService() {
    _subscribe();
  }

  final FirestoreService _firestore;
  final AttendanceService _attendance;
  StreamSubscription<List<AttendanceRecord>>? _subscription;

  SessionModel _session;
  final List<AttendanceRecord> _records = <AttendanceRecord>[];
  bool _loading = true;
  String? _error;
  bool _closing = false;

  SessionModel get session => _session;
  List<AttendanceRecord> get records =>
      List<AttendanceRecord>.unmodifiable(_records);
  bool get loading => _loading;
  String? get error => _error;
  bool get closing => _closing;

  int get presentCount => _countOf(AttendanceStatus.present);
  int get lateCount => _countOf(AttendanceStatus.late);
  int get excusedCount => _countOf(AttendanceStatus.excused);
  int get totalCount => _records.length;

  int _countOf(AttendanceStatus status) =>
      _records.where((AttendanceRecord r) => r.status == status).length;

  void _subscribe() {
    _subscription = _attendance.sessionAttendance(_session.id).listen(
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
        _error = 'Could not load the attendance list. $error';
        notifyListeners();
      },
    );
  }

  Future<bool> changeStatus(
    AttendanceRecord record,
    AttendanceStatus status,
  ) async {
    if (record.status == status) {
      return true;
    }
    // Optimistic update: the list is the teacher's live view during a class, so
    // the chip changes immediately and is rolled back if Firestore refuses.
    final int index =
        _records.indexWhere((AttendanceRecord r) => r.id == record.id);
    if (index != -1) {
      _records[index] = record.copyWith(status: status);
      notifyListeners();
    }
    try {
      await _attendance.updateStatus(recordId: record.id, status: status);
      return true;
    } on DataFailure catch (failure) {
      if (index != -1) {
        _records[index] = record;
      }
      _error = failure.message;
      notifyListeners();
      return false;
    }
  }

  Future<bool> closeSession() async {
    _closing = true;
    notifyListeners();
    try {
      await _firestore.closeSession(_session.id);
      _session = SessionModel(
        id: _session.id,
        classId: _session.classId,
        className: _session.className,
        teacherId: _session.teacherId,
        startedAt: _session.startedAt,
        isOpen: false,
        closedAt: DateTime.now(),
      );
      return true;
    } on DataFailure catch (failure) {
      _error = failure.message;
      return false;
    } finally {
      _closing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
