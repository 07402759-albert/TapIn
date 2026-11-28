import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/app_user.dart';
import '../../models/attendance_record.dart';
import '../../state/auth_state.dart';
import '../../state/scan_state.dart';
import '../../widgets/common.dart';
import '../../widgets/status_chip.dart';
import 'scan_screen.dart';
import 'student_history_screen.dart';

/// A student's home: one big button to scan, plus the last few records so the
/// app is useful even before the next class.
class StudentHomeScreen extends StatelessWidget {
  const StudentHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppUser? user = context.watch<AuthState>().user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return ChangeNotifierProvider<StudentHistoryState>(
      key: ValueKey<String>(user.uid),
      create: (_) => StudentHistoryState(student: user),
      child: _StudentHomeView(student: user),
    );
  }
}

class _StudentHomeView extends StatelessWidget {
  const _StudentHomeView({required this.student});

  final AppUser student;

  @override
  Widget build(BuildContext context) {
    final StudentHistoryState history = context.watch<StudentHistoryState>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'TapIn',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            Text(
              'Hi, ${student.firstName}',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: 'Sign out',
            onPressed: () => context.read<AuthState>().signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: <Widget>[
          _ScanCard(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const ScanScreen()),
              );
            },
          ),
          Gaps.h24,
          Row(
            children: <Widget>[
              Expanded(
                child: _MiniStat(
                  label: 'Present',
                  value: history.presentCount,
                  color: AppTheme.success,
                ),
              ),
              Gaps.w12,
              Expanded(
                child: _MiniStat(
                  label: 'Late',
                  value: history.lateCount,
                  color: AppTheme.warning,
                ),
              ),
              Gaps.w12,
              Expanded(
                child: _MiniStat(
                  label: 'Excused',
                  value: history.excusedCount,
                  color: AppTheme.neutral,
                ),
              ),
            ],
          ),
          Gaps.h24,
          SectionHeader(
            title: 'Recent attendance',
            trailing: TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StudentHistoryScreen(),
                  ),
                );
              },
              child: const Text('See all'),
            ),
          ),
          if (history.loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (history.records.isEmpty)
            const SurfaceCard(
              child: Text(
                'No scans yet. When your teacher shows the QR code, tap '
                '"Scan attendance".',
                style: TextStyle(fontSize: 13.5, height: 1.45),
              ),
            )
          else
            SurfaceCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: <Widget>[
                  for (int i = 0;
                      i < history.records.length.clamp(0, 4);
                      i++) ...<Widget>[
                    _HistoryRow(record: history.records[i]),
                    if (i != history.records.length.clamp(0, 4) - 1)
                      const Divider(height: 1),
                  ],
                ],
              ),
            ),
          if (history.error != null) ...<Widget>[
            Gaps.h12,
            Text(
              history.error!,
              style: TextStyle(fontSize: 12.5, color: scheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScanCard extends StatelessWidget {
  const _ScanCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(22),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Row(
                children: <Widget>[
                  Icon(
                    Icons.qr_code_scanner,
                    color: Colors.white,
                    size: 26,
                  ),
                  Gaps.w12,
                  Text(
                    'Scan attendance',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Gaps.h8,
              Text(
                'Point the camera at the code on the screen. Scanning twice is '
                'safe — the second one is ignored.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
              Gaps.h16,
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.camera_alt_outlined,
                        size: 16, color: scheme.primary),
                    Gaps.w8,
                    Text(
                      'Open camera',
                      style: TextStyle(
                        color: scheme.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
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
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: <Widget>[
          Text(
            '$value',
            style: TextStyle(
              fontSize: 20,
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

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  record.className,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Gaps.h4,
                Text(
                  '${Formatters.day(record.scannedAt)} · '
                  '${Formatters.clock(record.scannedAt)}',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          StatusChip(status: record.status, compact: true),
        ],
      ),
    );
  }
}
