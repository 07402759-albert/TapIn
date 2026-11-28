import 'package:cloud_firestore/cloud_firestore.dart';

/// One attendance-taking event: `sessions/{sessionId}`.
///
/// A session is opened by the teacher, shows a QR code for a short while and
/// is then closed. Attendance records point back at it.
class SessionModel {
  const SessionModel({
    required this.id,
    required this.classId,
    required this.className,
    required this.teacherId,
    required this.startedAt,
    required this.isOpen,
    this.closedAt,
  });

  final String id;
  final String classId;
  final String className;
  final String teacherId;
  final DateTime startedAt;
  final bool isOpen;
  final DateTime? closedAt;

  factory SessionModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return SessionModel(
      id: doc.id,
      classId: (data['classId'] as String?) ?? '',
      className: (data['className'] as String?) ?? '',
      teacherId: (data['teacherId'] as String?) ?? '',
      startedAt: _dateOrNow(data['startedAt']),
      isOpen: (data['isOpen'] as bool?) ?? false,
      closedAt: data['closedAt'] is Timestamp
          ? (data['closedAt'] as Timestamp).toDate()
          : null,
    );
  }

  static DateTime _dateOrNow(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    return DateTime.now();
  }
}
