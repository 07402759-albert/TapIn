import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/attendance_record.dart';
import '../models/class_model.dart';
import '../models/session_model.dart';
import '../services/firestore_service.dart';

/// One row of the per-student summary on a class.
class StudentSummary {
  const StudentSummary({
    required this.studentUid,
    required this.studentName,
    required this.studentNumber,
    required this.present,
    required this.late,
    required this.excused,
    required this.lastSeen,
  });

  final String studentUid;
  final String studentName;
  final String studentNumber;
  final int present;
  final int late;
  final int excused;
  final DateTime lastSeen;

  int get total => present + late + excused;
}

/// One class, opened by a teacher: its sessions and the summary built from its
/// attendance records.
class ClassDetailState extends ChangeNotifier {
  ClassDetailState({
    required this.classroom,
    FirestoreService? service,
  }) : _service = service ?? FirestoreService() {
    _subscribeSessions();
    _subscribeRecords();
  }

  final ClassModel classroom;
  final FirestoreService _service;

  StreamSubscription<List<SessionModel>>? _sessionSub;
  StreamSubscription<List<AttendanceRecord>>? _recordSub;

  final List<SessionModel> _sessions = <SessionModel>[];
  final List<AttendanceRecord> _records = <AttendanceRecord>[];
  bool _loading = true;
  String? _error;

  List<SessionModel> get sessions => List<SessionModel>.unmodifiable(_sessions);
  bool get loading => _loading;
  String? get error => _error;

  SessionModel? get openSession {
    for (final SessionModel session in _sessions) {
      if (session.isOpen) {
        return session;
      }
    }
    return null;
  }

  List<StudentSummary> get summaries {
    final Map<String, StudentSummary> byStudent = <String, StudentSummary>{};
    for (final AttendanceRecord record in _records) {
      final StudentSummary? existing = byStudent[record.studentUid];
      byStudent[record.studentUid] = StudentSummary(
        studentUid: record.studentUid,
        studentName: record.studentName,
        studentNumber: record.studentNumber,
        present: (existing?.present ?? 0) +
            (record.status == AttendanceStatus.present ? 1 : 0),
        late: (existing?.late ?? 0) +
            (record.status == AttendanceStatus.late ? 1 : 0),
        excused: (existing?.excused ?? 0) +
            (record.status == AttendanceStatus.excused ? 1 : 0),
        lastSeen:
            (existing == null || record.scannedAt.isAfter(existing.lastSeen))
                ? record.scannedAt
                : existing.lastSeen,
      );
    }
    final List<StudentSummary> rows = byStudent.values.toList()
      ..sort((StudentSummary a, StudentSummary b) =>
          a.studentName.toLowerCase().compareTo(b.studentName.toLowerCase()));
    return rows;
  }

  /// Attendance records of one session, used by the past-session screen.
  int recordsFor(String sessionId) =>
      _records.where((AttendanceRecord r) => r.sessionId == sessionId).length;

  bool _starting = false;
  bool get starting => _starting;

  /// Opens a session for this class and returns it, so the caller can push the
  /// live screen straight away. Any session left open is closed by the service.
  Future<SessionModel?> startSession() async {
    if (_starting) {
      return null;
    }
    _starting = true;
    notifyListeners();
    try {
      final SessionModel session = await _service.startSession(
        classroom: classroom,
        teacherId: classroom.teacherId,
      );
      return session;
    } on DataFailure catch (failure) {
      _error = failure.message;
      return null;
    } finally {
      _starting = false;
      notifyListeners();
    }
  }

  void _subscribeSessions() {
    _sessionSub = _service.classSessions(classroom.id).listen(
      (List<SessionModel> value) {
        _sessions
          ..clear()
          ..addAll(value);
        _loading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object error) {
        _loading = false;
        _error = 'Could not load the sessions. $error';
        notifyListeners();
      },
    );
  }

  void _subscribeRecords() {
    _recordSub = _service.classAttendance(classroom.id).listen(
      (List<AttendanceRecord> value) {
        _records
          ..clear()
          ..addAll(value);
        notifyListeners();
      },
      onError: (Object error) {
        _error = 'Could not load the attendance summary. $error';
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    _recordSub?.cancel();
    super.dispose();
  }
}
