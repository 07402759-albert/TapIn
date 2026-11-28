import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/student/scan_screen.dart';
import 'screens/student/student_history_screen.dart';
import 'screens/student/student_home_screen.dart';
import 'screens/teacher/teacher_home_screen.dart';
import 'state/auth_state.dart';

/// Named routes. Arguments are typed models rather than maps, so a screen
/// cannot be opened with the wrong data by accident.
class Routes {
  const Routes._();

  static const String splash = '/';
  static const String login = '/login';
  static const String register = '/register';

  // Screens that need a class or a session are pushed with a MaterialPageRoute
  // carrying the typed model instead of a named route with untyped arguments.
  static const String teacherHome = '/teacher';

  static const String studentHome = '/student';
  static const String scan = '/student/scan';
  static const String studentHistory = '/student/history';
}

class TapInApp extends StatelessWidget {
  const TapInApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const _AuthGate(),
      onGenerateRoute: _onGenerateRoute,
    );
  }

  Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case Routes.login:
        return MaterialPageRoute<void>(
          builder: (_) => const LoginScreen(),
          settings: settings,
        );
      case Routes.register:
        return MaterialPageRoute<void>(
          builder: (_) => const RegisterScreen(),
          settings: settings,
        );
      case Routes.teacherHome:
        return MaterialPageRoute<void>(
          builder: (_) => const TeacherHomeScreen(),
          settings: settings,
        );
      case Routes.studentHome:
        return MaterialPageRoute<void>(
          builder: (_) => const StudentHomeScreen(),
          settings: settings,
        );
      case Routes.scan:
        return MaterialPageRoute<void>(
          builder: (_) => const ScanScreen(),
          settings: settings,
        );
      case Routes.studentHistory:
        return MaterialPageRoute<void>(
          builder: (_) => const StudentHistoryScreen(),
          settings: settings,
        );
      default:
        return null;
    }
  }
}

/// Chooses the first screen from the signed-in state and the role on the
/// profile: this is why the role lives in Firestore and not only in Auth.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final AuthState auth = context.watch<AuthState>();

    switch (auth.status) {
      case AuthStatus.unknown:
        return const SplashScreen();
      case AuthStatus.signedOut:
        return const LoginScreen();
      case AuthStatus.profileProblem:
        return _ProfileProblemScreen(message: auth.error);
      case AuthStatus.signedIn:
        return auth.user!.isTeacher
            ? const TeacherHomeScreen()
            : const StudentHomeScreen();
    }
  }
}

class _ProfileProblemScreen extends StatelessWidget {
  const _ProfileProblemScreen({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const Icon(Icons.person_off_outlined, size: 40),
              Gaps.h16,
              const Text(
                'Your profile could not be loaded',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              Gaps.h8,
              Text(
                message ??
                    'The account exists but its profile document is missing. '
                        'Sign out and register again, or ask your teacher to '
                        'check the users collection.',
                textAlign: TextAlign.center,
              ),
              Gaps.h24,
              FilledButton(
                onPressed: () => context.read<AuthState>().signOut(),
                child: const Text('Sign out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
