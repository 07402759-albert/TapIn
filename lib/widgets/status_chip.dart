import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/attendance_record.dart';

/// Present / Late / Excused, in one place so the colour and wording never
/// drift between the teacher's list and the student's history.
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.status,
    this.compact = false,
    super.key,
  });

  final AttendanceStatus status;
  final bool compact;

  Color get _color {
    switch (status) {
      case AttendanceStatus.present:
        return AppTheme.success;
      case AttendanceStatus.late:
        return AppTheme.warning;
      case AttendanceStatus.excused:
        return AppTheme.neutral;
    }
  }

  IconData get _icon {
    switch (status) {
      case AttendanceStatus.present:
        return Icons.check_circle_outline;
      case AttendanceStatus.late:
        return Icons.schedule;
      case AttendanceStatus.excused:
        return Icons.event_busy_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(_icon, size: compact ? 12 : 14, color: _color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              color: _color,
              fontSize: compact ? 11 : 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
