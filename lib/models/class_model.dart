import 'package:cloud_firestore/cloud_firestore.dart';

/// A subject/section a teacher takes attendance for: `classes/{classId}`.
class ClassModel {
  const ClassModel({
    required this.id,
    required this.name,
    required this.section,
    required this.teacherId,
    required this.teacherName,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String section;
  final String teacherId;
  final String teacherName;
  final DateTime createdAt;

  String get displayName => '$name · $section';

  factory ClassModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final Map<String, dynamic> data = doc.data() ?? <String, dynamic>{};
    return ClassModel(
      id: doc.id,
      name: (data['name'] as String?) ?? 'Untitled class',
      section: (data['section'] as String?) ?? '',
      teacherId: (data['teacherId'] as String?) ?? '',
      teacherName: (data['teacherName'] as String?) ?? '',
      createdAt: _dateOrNow(data['createdAt']),
    );
  }

  static DateTime _dateOrNow(Object? value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    return DateTime.now();
  }
}
