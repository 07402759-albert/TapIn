import 'package:cloud_firestore/cloud_firestore.dart';

/// A student's attendance for one session.
enum AttendanceStatus {
  present,
  late,
  excused;

  static AttendanceStatus fromWire(String? raw) {
    return AttendanceStatus.values.firstWhere(
      (AttendanceStatus value) => value.name == raw,
      orElse: () => AttendanceStatus.present,
    );
  }

  String get label => switch (this) {
        AttendanceStatus.present => 'Present',
        AttendanceStatus.late => 'Late',
        AttendanceStatus.excused => 'Excused',
      };
}

/// `attendance/{sessionId_studentUid}`.
///
/// The document id is derived from the session and the student, so Firestore
/// itself refuses a second record for the same student in the same session —
/// no transaction needed to stop double scans.
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.sessionId,
    required this.classId,
    required this.className,
    required this.studentUid,
    required this.studentName,
    required this.studentNumber,
    required this.scannedAt,
    required this.status,
  });

  final String id;
  final String sessionId;
  final String classId;
  final String className;
  final String studentUid;
  final String studentName;
  final String studentNumber;
  final DateTime scannedAt;
  final AttendanceStatus status;

  AttendanceRecord copyWith({AttendanceStatus? status}) {
    return AttendanceRecord(
      id: id,
      sessionId: sessionId,
      classId: classId,
      className: className,
      studentUid: studentUid,
      studentName: studentName,
      studentNumber: studentNumber,
      scannedAt: scannedAt,
      status: status ?? this.status,
    );
  }

  factory AttendanceRecord.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return AttendanceRecord(
      id: doc.id,
      sessionId: (data['sessionId'] as String?) ?? '',
      classId: (data['classId'] as String?) ?? '',
      className: (data['className'] as String?) ?? '',
      studentUid: (data['studentId'] as String?) ?? '',
      studentName: (data['studentName'] as String?) ?? 'Student',
      studentNumber: (data['studentNumber'] as String?) ?? '',
      scannedAt: data['scannedAt'] is Timestamp
          ? (data['scannedAt'] as Timestamp).toDate()
          : DateTime.now(),
      status: AttendanceStatus.fromWire(data['status'] as String?),
    );
  }
}
