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

/// A student's full attendance history, grouped by class.
class StudentHistoryScreen extends StatelessWidget {
  const StudentHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppUser? user = context.watch<AuthState>().user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return ChangeNotifierProvider<StudentHistoryState>(
      create: (_) => StudentHistoryState(student: user),
      child: const _HistoryView(),
    );
  }
}

class _HistoryView extends StatelessWidget {
  const _HistoryView();

  @override
  Widget build(BuildContext context) {
    final StudentHistoryState history = context.watch<StudentHistoryState>();
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Map<String, List<AttendanceRecord>> grouped = history.byClass;

    return Scaffold(
      appBar: AppBar(title: const Text('My attendance')),
      body: history.loading
          ? const Center(child: CircularProgressIndicator())
          : history.isEmpty
              ? const EmptyState(
                  icon: Icons.event_note_outlined,
                  title: 'Nothing here yet',
                  message: 'Records appear here after your first scan.',
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  children: <Widget>[
                    SurfaceCard(
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: _Total(
                              label: 'Present',
                              value: history.presentCount,
                              color: AppTheme.success,
                            ),
                          ),
                          Expanded(
                            child: _Total(
                              label: 'Late',
                              value: history.lateCount,
                              color: AppTheme.warning,
                            ),
                          ),
                          Expanded(
                            child: _Total(
                              label: 'Excused',
                              value: history.excusedCount,
                              color: AppTheme.neutral,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Gaps.h24,
                    for (final MapEntry<String, List<AttendanceRecord>> entry
                        in grouped.entries) ...<Widget>[
                      SectionHeader(
                        title: entry.key,
                        trailing: Text(
                          Formatters.count(entry.value.length, 'record'),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      SurfaceCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: <Widget>[
                            for (int i = 0;
                                i < entry.value.length;
                                i++) ...<Widget>[
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            Formatters.day(
                                              entry.value[i].scannedAt,
                                            ),
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Gaps.h4,
                                          Text(
                                            Formatters.clock(
                                              entry.value[i].scannedAt,
                                            ),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    StatusChip(
                                      status: entry.value[i].status,
                                      compact: true,
                                    ),
                                  ],
                                ),
                              ),
                              if (i != entry.value.length - 1)
                                const Divider(height: 1),
                            ],
                          ],
                        ),
                      ),
                      Gaps.h24,
                    ],
                    if (history.error != null)
                      Text(
                        history.error!,
                        style: TextStyle(fontSize: 12.5, color: scheme.error),
                      ),
                  ],
                ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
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
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
