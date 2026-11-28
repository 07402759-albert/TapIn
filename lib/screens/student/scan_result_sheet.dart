import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models/attendance_record.dart';
import '../../services/attendance_service.dart';

/// The answer to a scan: recorded, already recorded, expired, closed, or not a
/// TapIn code. Returns true when the student wants to scan again.
Future<bool> showScanResultSheet(
  BuildContext context,
  ScanResult result,
) async {
  final bool? again = await showModalBottomSheet<bool>(
    context: context,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: false,
    builder: (BuildContext context) => _ScanResultSheet(result: result),
  );
  return again ?? false;
}

class _ScanResultSheet extends StatelessWidget {
  const _ScanResultSheet({required this.result});

  final ScanResult result;

  _Look _lookFor(BuildContext context) {
    switch (result.outcome) {
      case ScanOutcome.marked:
        return result.status == AttendanceStatus.late
            ? const _Look(
                icon: Icons.schedule,
                color: AppTheme.warning,
                title: 'Recorded — you are late',
                body: 'Your teacher can see the time you scanned.',
              )
            : const _Look(
                icon: Icons.check_circle,
                color: AppTheme.success,
                title: 'You are in',
                body: 'Attendance recorded. You can put your phone away.',
              );
      case ScanOutcome.alreadyMarked:
        return const _Look(
          icon: Icons.info_outline,
          color: AppTheme.neutral,
          title: 'Already recorded',
          body: 'Your attendance for this session was saved the first time.',
        );
      case ScanOutcome.expired:
        return const _Look(
          icon: Icons.timer_off_outlined,
          color: AppTheme.warning,
          title: 'That code expired',
          body:
              'The code on the screen changes every few seconds. Scan the one '
              'showing right now.',
        );
      case ScanOutcome.closed:
        return const _Look(
          icon: Icons.lock_outline,
          color: AppTheme.neutral,
          title: 'Attendance is closed',
          body: 'The teacher has ended this session.',
        );
      case ScanOutcome.sessionMissing:
        return const _Look(
          icon: Icons.search_off,
          color: AppTheme.neutral,
          title: 'Session not found',
          body: 'Ask your teacher to start a new session.',
        );
      case ScanOutcome.notTapIn:
        return const _Look(
          icon: Icons.qr_code_2,
          color: AppTheme.neutral,
          title: 'Not a TapIn code',
          body: 'That QR code is not an attendance code for this app.',
        );
      case ScanOutcome.wrongVersion:
        return const _Look(
          icon: Icons.system_update_alt,
          color: AppTheme.warning,
          title: 'Update TapIn',
          body: 'The code was made by a newer version of the app.',
        );
      case ScanOutcome.failed:
        return _Look(
          icon: Icons.error_outline,
          color: Theme.of(context).colorScheme.error,
          title: 'Could not save it',
          body: result.message.isEmpty
              ? 'Something went wrong. Try scanning again.'
              : result.message,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final _Look look = _lookFor(context);
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool success = result.isSuccess;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: look.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(look.icon, size: 36, color: look.color),
            ),
            Gaps.h16,
            Text(
              look.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
            ),
            Gaps.h8,
            Text(
              look.body,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (success && result.className != null) ...<Widget>[
              Gaps.h16,
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.menu_book_outlined,
                        size: 16, color: scheme.primary),
                    Gaps.w8,
                    Text(
                      result.className!,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            Gaps.h24,
            FilledButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(success ? 'Done' : 'Close'),
            ),
            if (!success) ...<Widget>[
              Gaps.h8,
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Scan again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Look {
  const _Look({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;
}
