import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/app_user.dart';
import '../models/attendance_record.dart';
import '../models/session_model.dart';
import 'firestore_service.dart' show DataFailure;
import 'qr_service.dart';

/// The outcome of a scan, in the terms the student sees.
enum ScanOutcome {
  marked,
  alreadyMarked,
  expired,
  closed,
  sessionMissing,
  notTapIn,
  wrongVersion,
  failed,
}

class ScanResult {
  const ScanResult({
    required this.outcome,
    this.message = '',
    this.status,
    this.className,
  });

  final ScanOutcome outcome;
  final String message;
  final AttendanceStatus? status;
  final String? className;

  bool get isSuccess => outcome == ScanOutcome.marked;
}

/// Reading, writing and correcting attendance records.
///
/// The scan path lives here rather than in the scan screen so it can be tested
/// without a camera: give it a payload, a student and the two Remote Config
/// numbers, and it decides what should happen.
class AttendanceService {
  AttendanceService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _attendance =>
      _db.collection(AppConstants.attendanceCollection);

  /// Document id chosen so Firestore rejects a second scan by the same student
  /// in the same session.
  String recordId(String sessionId, String studentUid) =>
      '${sessionId}_$studentUid';

  /// Live list for the teacher's session screen.
  Stream<List<AttendanceRecord>> sessionAttendance(String sessionId) {
    return _attendance
        .where('sessionId', isEqualTo: sessionId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<AttendanceRecord> records = snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              AttendanceRecord.fromDoc(doc))
          .toList()
        ..sort((AttendanceRecord a, AttendanceRecord b) =>
            a.scannedAt.compareTo(b.scannedAt));
      return records;
    });
  }

  /// A student's own history, newest first.
  Stream<List<AttendanceRecord>> studentAttendance(String studentUid) {
    return _attendance
        .where('studentId', isEqualTo: studentUid)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<AttendanceRecord> records = snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              AttendanceRecord.fromDoc(doc))
          .toList()
        ..sort((AttendanceRecord a, AttendanceRecord b) =>
            b.scannedAt.compareTo(a.scannedAt));
      return records;
    });
  }

  /// Turns a scanned QR string into an attendance record.
  ///
  /// Order matters: the payload is checked offline first, then the session is
  /// read from Firestore, then freshness, then the Present/Late cutoff.
  Future<ScanResult> markFromQr({
    required String rawValue,
    required AppUser student,
    required int qrValidMinutes,
    required int lateAfterMinutes,
    DateTime? now,
  }) async {
    final DateTime moment = now ?? DateTime.now();
    final QrPayload? payload = QrPayload.tryParse(rawValue);
    if (payload == null) {
      return const ScanResult(outcome: ScanOutcome.notTapIn);
    }
    if (payload.version != AppConstants.qrPayloadVersion) {
      return const ScanResult(
        outcome: ScanOutcome.wrongVersion,
        message: 'This code was made by a newer version of TapIn. '
            'Update the app and scan again.',
      );
    }
    if (!payload.isFresh(validMinutes: qrValidMinutes, now: moment)) {
      return const ScanResult(
        outcome: ScanOutcome.expired,
        message: 'That code has expired. Ask your teacher to show the new one.',
      );
    }

    SessionModel? session;
    try {
      final DocumentSnapshot<Map<String, dynamic>> snapshot = await _db
          .collection(AppConstants.sessionsCollection)
          .doc(payload.sessionId)
          .get();
      if (!snapshot.exists) {
        return const ScanResult(
          outcome: ScanOutcome.sessionMissing,
          message:
              'That session no longer exists. Ask your teacher to start a new one.',
        );
      }
      session = SessionModel.fromDoc(snapshot);
    } on FirebaseException catch (error) {
      return ScanResult(
        outcome: ScanOutcome.failed,
        message: _messageFor(error),
      );
    }

    if (!session.isOpen) {
      return ScanResult(
        outcome: ScanOutcome.closed,
        message: 'Attendance for ${session.className} is already closed.',
      );
    }

    final AttendanceStatus status = statusFor(
      startedAt: session.startedAt,
      scannedAt: moment,
      lateAfterMinutes: lateAfterMinutes,
    );

    try {
      await _attendance.doc(recordId(session.id, student.uid)).set(
        <String, dynamic>{
          'sessionId': session.id,
          'classId': session.classId,
          'className': session.className,
          'studentId': student.uid,
          'studentName': student.name,
          'studentNumber': student.studentNumber ?? '',
          'scannedAt': Timestamp.fromDate(moment),
          'status': status.name,
        },
      );
    } on FirebaseException catch (error) {
      // A first scan is a create, which the rules allow. A second scan writes to
      // an existing document, which Firestore treats as an update, and the
      // rules allow updates only for the teacher — so a repeat scan arrives
      // here as permission-denied. Existence tells the two cases apart.
      if (error.code == 'permission-denied' &&
          await _alreadyRecorded(session.id, student.uid)) {
        return ScanResult(
          outcome: ScanOutcome.alreadyMarked,
          className: session.className,
          message: 'You already scanned in for ${session.className}.',
        );
      }
      return ScanResult(
        outcome: ScanOutcome.failed,
        message: _messageFor(error),
      );
    }

    await _updateRoster(session: session, student: student, moment: moment);

    return ScanResult(
      outcome: ScanOutcome.marked,
      status: status,
      className: session.className,
    );
  }

  /// Present until the cutoff has fully passed. Compares whole durations:
  /// `Duration.inMinutes` truncates, which let a scan at 15 min 59 s count as
  /// Present with a 15-minute cutoff.
  static AttendanceStatus statusFor({
    required DateTime startedAt,
    required DateTime scannedAt,
    required int lateAfterMinutes,
  }) {
    return scannedAt.difference(startedAt) > Duration(minutes: lateAfterMinutes)
        ? AttendanceStatus.late
        : AttendanceStatus.present;
  }

  /// Checks whether the student already has a record for this session. The
  /// student is allowed to read their own record, so this read never trips the
  /// rules.
  Future<bool> _alreadyRecorded(String sessionId, String studentUid) async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> existing =
          await _attendance.doc(recordId(sessionId, studentUid)).get();
      return existing.exists;
    } on FirebaseException {
      return false;
    }
  }

  /// Class roster subcollection: `classes/{classId}/students/{studentUid}`.
  ///
  /// Merge-set so the first scan creates the row and later scans update it.
  /// The attendance record is already saved by the time this runs, so a roster
  /// failure is swallowed rather than turning a good scan into an error.
  Future<void> _updateRoster({
    required SessionModel session,
    required AppUser student,
    required DateTime moment,
  }) async {
    try {
      await _db
          .collection(AppConstants.classesCollection)
          .doc(session.classId)
          .collection(AppConstants.classStudentsSubcollection)
          .doc(student.uid)
          .set(
        <String, dynamic>{
          'studentId': student.uid,
          'studentName': student.name,
          'studentNumber': student.studentNumber ?? '',
          'lastScanAt': Timestamp.fromDate(moment),
          'scanCount': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
    } on FirebaseException {
      // Best effort: the roster is a convenience, the attendance row is the record.
    }
  }

  /// Teacher-only correction, e.g. Present to Excused.
  Future<void> updateStatus({
    required String recordId,
    required AttendanceStatus status,
  }) async {
    try {
      await _attendance.doc(recordId).update(<String, dynamic>{
        'status': status.name,
      });
    } on FirebaseException catch (error) {
      throw DataFailure(_messageFor(error));
    }
  }

  String _messageFor(FirebaseException error) {
    switch (error.code) {
      case 'already-exists':
        return 'You already scanned in for this session.';
      case 'permission-denied':
        return 'The app is not allowed to save that. Check the Firestore '
            'rules, or ask your teacher.';
      case 'unavailable':
        return 'No connection to the server. Check your internet and try again.';
      default:
        return error.message ?? 'Could not save the attendance. Try again.';
    }
  }
}
