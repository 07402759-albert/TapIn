import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/attendance_record.dart';
import '../../models/session_model.dart';
import '../../services/qr_service.dart';
import '../../state/session_state.dart';
import '../../state/settings_state.dart';
import '../../widgets/common.dart';
import '../../widgets/status_chip.dart';

/// The teacher's session screen: a QR code that rotates, a list that fills up
/// live, and the Excused correction.
class LiveSessionScreen extends StatelessWidget {
  const LiveSessionScreen({required this.session, super.key});

  final SessionModel session;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SessionState>(
      create: (_) => SessionState(session: session),
      child: _LiveSessionView(initialSession: session),
    );
  }
}

class _LiveSessionView extends StatefulWidget {
  const _LiveSessionView({required this.initialSession});

  final SessionModel initialSession;

  @override
  State<_LiveSessionView> createState() => _LiveSessionViewState();
}

class _LiveSessionViewState extends State<_LiveSessionView> {
  final QrService _qr = QrService();
  Timer? _ticker;
  late QrPayload _payload;
  int _secondsLeft = AppConstants.qrRefreshSeconds;

  @override
  void initState() {
    super.initState();
    _payload = _qr.buildFor(widget.initialSession);
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) {
      return;
    }
    final SessionState state = context.read<SessionState>();
    if (!state.session.isOpen) {
      // Nothing to rotate once the session is closed; stop the timer so the
      // screen does not keep rebuilding.
      _ticker?.cancel();
      setState(() {});
      return;
    }
    setState(() {
      _secondsLeft--;
      if (_secondsLeft <= 0) {
        _payload = _qr.buildFor(state.session);
        _secondsLeft = AppConstants.qrRefreshSeconds;
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _closeSession(BuildContext context) async {
    final SessionState state = context.read<SessionState>();
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Close attendance?'),
        content: const Text(
          'Students can no longer scan after this. You can still correct a '
          'student\'s status later.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep open'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Close session'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) {
      return;
    }
    final bool ok = await state.closeSession();
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(ok ? 'Attendance closed.' : 'Could not close the session.'),
      ),
    );
  }

  Future<void> _editStatus(
    BuildContext context,
    AttendanceRecord record,
  ) async {
    final AttendanceStatus? chosen =
        await showModalBottomSheet<AttendanceStatus>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
              child: Row(
                children: <Widget>[
                  InitialsAvatar(name: record.studentName, size: 36),
                  Gaps.w12,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          record.studentName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Scanned ${Formatters.clock(record.scannedAt)}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            for (final AttendanceStatus status in AttendanceStatus.values)
              ListTile(
                leading: Icon(
                  status == record.status
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                ),
                title: Text(status.label),
                onTap: () => Navigator.of(context).pop(status),
              ),
            Gaps.h8,
          ],
        ),
      ),
    );

    if (chosen == null || !context.mounted) {
      return;
    }
    final SessionState state = context.read<SessionState>();
    final bool ok = await state.changeStatus(record, chosen);
    if (!context.mounted) {
      return;
    }
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(state.error ?? 'Could not update the record.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final SessionState state = context.watch<SessionState>();
    final SettingsState settings = context.watch<SettingsState>();
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool isOpen = state.session.isOpen;

    return Scaffold(
      appBar: AppBar(
        title: Text(state.session.className),
        actions: <Widget>[
          if (isOpen)
            TextButton(
              onPressed: state.closing ? null : () => _closeSession(context),
              child: const Text('Close'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async =>
            Future<void>.delayed(const Duration(milliseconds: 300)),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: <Widget>[
            Center(
              child: Text(
                'Started ${Formatters.clock(state.session.startedAt)} · '
                '${Formatters.relative(state.session.startedAt)}',
                style:
                    TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
              ),
            ),
            Gaps.h16,
            _QrPanel(
              isOpen: isOpen,
              payload: _payload,
              secondsLeft: _secondsLeft,
              validMinutes: settings.qrValidMinutes,
            ),
            Gaps.h12,
            Center(
              child: Text(
                isOpen
                    ? 'Codes stay valid for ${settings.qrValidMinutes} min · '
                        'counts as Late after ${settings.lateAfterMinutes} min'
                    : 'Attendance is closed',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
            Gaps.h24,
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatCard(
                    label: 'Present',
                    value: state.presentCount,
                    color: AppTheme.success,
                  ),
                ),
                Gaps.w12,
                Expanded(
                  child: _StatCard(
                    label: 'Late',
                    value: state.lateCount,
                    color: AppTheme.warning,
                  ),
                ),
                Gaps.w12,
                Expanded(
                  child: _StatCard(
                    label: 'Excused',
                    value: state.excusedCount,
                    color: AppTheme.neutral,
                  ),
                ),
              ],
            ),
            Gaps.h24,
            SectionHeader(
              title: 'Attendance',
              trailing: Text(
                Formatters.count(state.totalCount, 'scan'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            if (state.loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.records.isEmpty)
              SurfaceCard(
                child: Row(
                  children: <Widget>[
                    Icon(Icons.hourglass_empty, color: scheme.onSurfaceVariant),
                    Gaps.w12,
                    Expanded(
                      child: Text(
                        'Waiting for the first student to scan…',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              SurfaceCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < state.records.length; i++) ...<Widget>[
                      _AttendanceRow(
                        record: state.records[i],
                        onTap: () => _editStatus(context, state.records[i]),
                      ),
                      if (i != state.records.length - 1)
                        const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            Gaps.h16,
            Text(
              'Tap a student to change Present, Late or Excused.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            if (state.error != null) ...<Widget>[
              Gaps.h12,
              Text(
                state.error!,
                style: TextStyle(fontSize: 12.5, color: scheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QrPanel extends StatelessWidget {
  const _QrPanel({
    required this.isOpen,
    required this.payload,
    required this.secondsLeft,
    required this.validMinutes,
  });

  final bool isOpen;
  final QrPayload payload;
  final int secondsLeft;
  final int validMinutes;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    if (!isOpen) {
      return SurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        child: Column(
          children: <Widget>[
            Icon(Icons.lock_outline, size: 36, color: scheme.onSurfaceVariant),
            Gaps.h12,
            const Text(
              'Session closed',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Gaps.h4,
            Text(
              'The QR code is no longer shown.',
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
      child: Column(
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.6)),
            ),
            child: QrImageView(
              data: payload.encode(),
              version: QrVersions.auto,
              size: 232,
              backgroundColor: Colors.white,
              // Explicit eye colour keeps the code scannable on every phone.
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Colors.black,
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Colors.black,
              ),
            ),
          ),
          Gaps.h16,
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  value: secondsLeft / AppConstants.qrRefreshSeconds,
                  strokeWidth: 2.2,
                ),
              ),
              Gaps.w8,
              Text(
                'New code in ${secondsLeft}s',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          // Debug builds only: lets a student account on an emulator (which
          // cannot point a camera at this screen) paste the code instead.
          if (kDebugMode) ...<Widget>[
            Gaps.h8,
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(text: payload.encode()),
                );
                if (!context.mounted) {
                  return;
                }
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Code copied. It stays valid for $validMinutes min.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy code (testing)'),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Column(
        children: <Widget>[
          Text(
            '$value',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          Gaps.h4,
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceRow extends StatelessWidget {
  const _AttendanceRow({required this.record, required this.onTap});

  final AttendanceRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: <Widget>[
            InitialsAvatar(name: record.studentName, size: 38),
            Gaps.w12,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    record.studentName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Gaps.h4,
                  Text(
                    record.studentNumber.isEmpty
                        ? 'Scanned ${Formatters.clock(record.scannedAt)}'
                        : '${record.studentNumber} · scanned '
                            '${Formatters.clock(record.scannedAt)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            StatusChip(status: record.status),
            const SizedBox(width: 4),
            Icon(Icons.more_vert, size: 18, color: scheme.outline),
          ],
        ),
      ),
    );
  }
}
