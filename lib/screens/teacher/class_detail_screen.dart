import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../models/class_model.dart';
import '../../models/session_model.dart';
import '../../state/class_detail_state.dart';
import '../../widgets/common.dart';
import 'live_session_screen.dart';

/// One class as the teacher sees it: start a session, look at past sessions,
/// and see the per-student summary across all of them.
class ClassDetailScreen extends StatelessWidget {
  const ClassDetailScreen({required this.classroom, super.key});

  final ClassModel classroom;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ClassDetailState>(
      create: (_) => ClassDetailState(classroom: classroom),
      child: _ClassDetailView(classroom: classroom),
    );
  }
}

class _ClassDetailView extends StatelessWidget {
  const _ClassDetailView({required this.classroom});

  final ClassModel classroom;

  Future<void> _startSession(BuildContext context) async {
    final ClassDetailState state = context.read<ClassDetailState>();
    final SessionModel? session = await state.startSession();
    if (!context.mounted) {
      return;
    }
    if (session == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(state.error ?? 'Could not start the session.')),
      );
      return;
    }
    _openSession(context, session);
  }

  void _openSession(BuildContext context, SessionModel session) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LiveSessionScreen(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ClassDetailState state = context.watch<ClassDetailState>();
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final SessionModel? open = state.openSession;

    return Scaffold(
      appBar: AppBar(title: Text(classroom.name)),
      body: RefreshIndicator(
        onRefresh: () async =>
            Future<void>.delayed(const Duration(milliseconds: 300)),
        child: state.loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: <Widget>[
                  Text(
                    classroom.section.isEmpty
                        ? 'No section'
                        : classroom.section,
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  Gaps.h16,
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Icon(
                              open == null
                                  ? Icons.qr_code_2
                                  : Icons.play_circle_outline,
                              color: scheme.primary,
                            ),
                            Gaps.w12,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    open == null
                                        ? 'Take attendance'
                                        : 'A session is open',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Gaps.h4,
                                  Text(
                                    open == null
                                        ? 'Show a QR code students scan with their phones.'
                                        : 'Started ${Formatters.relative(open.startedAt)}. '
                                            'Resume it to show the code again.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      height: 1.4,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Gaps.h16,
                        FilledButton.icon(
                          onPressed: state.starting
                              ? null
                              : () => open == null
                                  ? _startSession(context)
                                  : _openSession(context, open),
                          icon: Icon(
                            open == null ? Icons.play_arrow : Icons.open_in_new,
                          ),
                          label: Text(
                            open == null ? 'Start session' : 'Resume session',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Gaps.h24,
                  SectionHeader(
                    title: 'Sessions',
                    trailing: Text(
                      Formatters.count(state.sessions.length, 'session'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (state.sessions.isEmpty)
                    SurfaceCard(
                      child: Text(
                        'No sessions yet. Start one to take attendance.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    ...state.sessions.map(
                      (SessionModel session) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: SurfaceCard(
                          onTap: () => _openSession(context, session),
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      '${Formatters.day(session.startedAt)} · '
                                      '${Formatters.clock(session.startedAt)}',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Gaps.h4,
                                    Text(
                                      '${Formatters.count(state.recordsFor(session.id), 'scan')} '
                                      '${session.isOpen ? '· open now' : ''}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (session.isOpen)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        scheme.primary.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Open',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                              const Icon(Icons.chevron_right),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Gaps.h24,
                  SectionHeader(
                    title: 'Summary by student',
                    trailing: Text(
                      Formatters.count(state.summaries.length, 'student'),
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (state.summaries.isEmpty)
                    SurfaceCard(
                      child: Text(
                        'The summary appears once students start scanning.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    SurfaceCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: <Widget>[
                          for (int i = 0; i < state.summaries.length; i++) ...[
                            _SummaryRow(summary: state.summaries[i]),
                            if (i != state.summaries.length - 1)
                              const Divider(height: 1),
                          ],
                        ],
                      ),
                    ),
                  if (state.error != null) ...<Widget>[
                    Gaps.h16,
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.summary});

  final StudentSummary summary;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: <Widget>[
          InitialsAvatar(name: summary.studentName, size: 36),
          Gaps.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  summary.studentName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (summary.studentNumber.isNotEmpty)
                  Text(
                    summary.studentNumber,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          _CountPill(
            value: summary.present,
            label: 'P',
            color: AppTheme.success,
          ),
          Gaps.w8,
          _CountPill(value: summary.late, label: 'L', color: AppTheme.warning),
          Gaps.w8,
          _CountPill(
            value: summary.excused,
            label: 'E',
            color: AppTheme.neutral,
          ),
        ],
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  const _CountPill({
    required this.value,
    required this.label,
    required this.color,
  });

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$value$label',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
