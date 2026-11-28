import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/attendance_record.dart';
import '../models/class_model.dart';
import '../models/session_model.dart';

class DataFailure implements Exception {
  const DataFailure(this.message);

  final String message;

  @override
  String toString() => 'DataFailure: $message';
}

/// Classes and sessions: everything the teacher creates.
///
/// Reads are exposed as streams so the UI reacts to Firestore instead of
/// polling; writes are small awaitable calls.
class FirestoreService {
  FirestoreService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _classes =>
      _db.collection(AppConstants.classesCollection);
  CollectionReference<Map<String, dynamic>> get _sessions =>
      _db.collection(AppConstants.sessionsCollection);

  // --- Classes --------------------------------------------------------------

  /// A teacher's classes, newest first.
  ///
  /// The sort happens in Dart on purpose: a Firestore query that filters on one
  /// field and orders by another needs a composite index, and deploying one is
  /// extra setup for a list this small.
  Stream<List<ClassModel>> teacherClasses(String teacherId) {
    return _classes
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<ClassModel> classes = snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              ClassModel.fromDoc(doc))
          .toList()
        ..sort(
            (ClassModel a, ClassModel b) => b.createdAt.compareTo(a.createdAt));
      return classes;
    });
  }

  Stream<ClassModel?> classById(String classId) {
    return _classes.doc(classId).snapshots().map(
          (DocumentSnapshot<Map<String, dynamic>> snapshot) =>
              snapshot.exists ? ClassModel.fromDoc(snapshot) : null,
        );
  }

  Future<ClassModel> createClass({
    required String name,
    required String section,
    required String teacherId,
    required String teacherName,
  }) async {
    final DocumentReference<Map<String, dynamic>> ref = _classes.doc();
    final ClassModel model = ClassModel(
      id: ref.id,
      name: name.trim(),
      section: section.trim(),
      teacherId: teacherId,
      teacherName: teacherName,
      createdAt: DateTime.now(),
    );
    try {
      await ref.set(<String, dynamic>{
        'name': model.name,
        'section': model.section,
        'teacherId': model.teacherId,
        'teacherName': model.teacherName,
        'createdAt': Timestamp.fromDate(model.createdAt),
      });
    } on FirebaseException catch (error) {
      throw DataFailure(_messageFor(error));
    }
    return model;
  }

  // --- Sessions -------------------------------------------------------------

  /// Sessions of one class, newest first (sorted in Dart, see
  /// [teacherClasses]).
  Stream<List<SessionModel>> classSessions(String classId) {
    return _sessions
        .where('classId', isEqualTo: classId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
      final List<SessionModel> sessions = snapshot.docs
          .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) =>
              SessionModel.fromDoc(doc))
          .toList()
        ..sort((SessionModel a, SessionModel b) =>
            b.startedAt.compareTo(a.startedAt));
      return sessions;
    });
  }

  Stream<SessionModel?> sessionById(String sessionId) {
    return _sessions.doc(sessionId).snapshots().map(
          (DocumentSnapshot<Map<String, dynamic>> snapshot) =>
              snapshot.exists ? SessionModel.fromDoc(snapshot) : null,
        );
  }

  /// Opens a new session and returns it. Only one session per class should be
  /// open at a time, so any open one is closed first.
  Future<SessionModel> startSession({
    required ClassModel classroom,
    required String teacherId,
  }) async {
    final DocumentReference<Map<String, dynamic>> ref = _sessions.doc();
    final SessionModel model = SessionModel(
      id: ref.id,
      classId: classroom.id,
      className: classroom.displayName,
      teacherId: teacherId,
      startedAt: DateTime.now(),
      isOpen: true,
    );
    try {
      await closeOpenSessions(classroom.id);
      await ref.set(<String, dynamic>{
        'classId': model.classId,
        'className': model.className,
        'teacherId': model.teacherId,
        'startedAt': Timestamp.fromDate(model.startedAt),
        'isOpen': true,
      });
    } on FirebaseException catch (error) {
      throw DataFailure(_messageFor(error));
    }
    return model;
  }

  Future<void> closeSession(String sessionId) async {
    try {
      await _sessions.doc(sessionId).update(<String, dynamic>{
        'isOpen': false,
        'closedAt': Timestamp.fromDate(DateTime.now()),
      });
    } on FirebaseException catch (error) {
      throw DataFailure(_messageFor(error));
    }
  }

  /// Tidies up a class that already had an open session (a teacher who forgot
  /// to close it). Failures here must not stop the new session.
  Future<void> closeOpenSessions(String classId) async {
    try {
      final QuerySnapshot<Map<String, dynamic>> open = await _sessions
          .where('classId', isEqualTo: classId)
          .where('isOpen', isEqualTo: true)
          .get();
      if (open.docs.isEmpty) {
        return;
      }
      final WriteBatch batch = _db.batch();
      for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in open.docs) {
        batch.update(doc.reference, <String, dynamic>{
          'isOpen': false,
          'closedAt': Timestamp.fromDate(DateTime.now()),
        });
      }
      await batch.commit();
    } on FirebaseException {
      // The new session is what matters; a stale open flag is reported by the
      // class screen instead of blocking here.
    }
  }

  // --- Reports --------------------------------------------------------------

  /// Every attendance record of a class, used for the per-student summary.
  Stream<List<AttendanceRecord>> classAttendance(String classId) {
    return _db
        .collection(AppConstants.attendanceCollection)
        .where('classId', isEqualTo: classId)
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

  String _messageFor(FirebaseException error) {
    if (error.code == 'permission-denied') {
      return 'You do not have access to that. Ask your teacher to check the '
          'Firestore rules.';
    }
    if (error.code == 'unavailable') {
      return 'No connection to the server. Check your internet.';
    }
    return error.message ?? 'Firestore could not finish that request.';
  }
}
