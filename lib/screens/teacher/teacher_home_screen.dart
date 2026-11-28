import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/class_model.dart';
import '../../models/app_user.dart';
import '../../state/auth_state.dart';
import '../../state/class_list_state.dart';
import '../../widgets/common.dart';
import 'class_detail_screen.dart';
import 'create_class_screen.dart';

/// A teacher's home: their classes, and one button to add another.
class TeacherHomeScreen extends StatelessWidget {
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppUser? user = context.watch<AuthState>().user;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    // Keyed by uid so a different teacher signing in on the same phone gets a
    // fresh subscription instead of the previous teacher's list.
    return ChangeNotifierProvider<ClassListState>(
      key: ValueKey<String>(user.uid),
      create: (_) => ClassListState(teacher: user),
      child: const _TeacherHomeView(),
    );
  }
}

class _TeacherHomeView extends StatelessWidget {
  const _TeacherHomeView();

  Future<void> _signOut(BuildContext context) async {
    await context.read<AuthState>().signOut();
  }

  void _openCreateClass(BuildContext context) {
    // A pushed route sits outside this widget's subtree, so the state object
    // is handed over explicitly.
    final ClassListState classes = context.read<ClassListState>();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChangeNotifierProvider<ClassListState>.value(
          value: classes,
          child: const CreateClassScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppUser? user = context.watch<AuthState>().user;
    final ClassListState classes = context.watch<ClassListState>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'My classes',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            if (user != null)
              Text(
                'Hi, ${user.firstName}',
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
            onPressed: () => _signOut(context),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateClass(context),
        icon: const Icon(Icons.add),
        label: const Text('New class'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          // The list is a Firestore stream, so there is nothing to re-fetch:
          // this exists so the pull gesture does not feel dead.
          await Future<void>.delayed(const Duration(milliseconds: 400));
        },
        child: _buildBody(context, classes),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ClassListState classes) {
    if (classes.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (classes.error != null && classes.classes.isEmpty) {
      return ListView(
        children: <Widget>[
          EmptyState(
            icon: Icons.cloud_off,
            title: 'Classes could not load',
            message: classes.error!,
          ),
        ],
      );
    }
    if (classes.isEmpty) {
      return ListView(
        children: const <Widget>[
          EmptyState(
            icon: Icons.class_outlined,
            title: 'No classes yet',
            message: 'Tap "New class" to add one, then start an attendance '
                'session and show the QR code to your students.',
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: classes.classes.length,
      separatorBuilder: (_, __) => Gaps.h12,
      itemBuilder: (BuildContext context, int index) {
        final ClassModel classroom = classes.classes[index];
        return SurfaceCard(
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ClassDetailScreen(classroom: classroom),
              ),
            );
          },
          child: Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primary
                      .withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.menu_book_outlined,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              Gaps.w12,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      classroom.name,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Gaps.h4,
                    Text(
                      classroom.section.isEmpty
                          ? 'No section'
                          : classroom.section,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        );
      },
    );
  }
}
