import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import 'app.dart';
import 'core/theme.dart';
import 'firebase_options.dart';
import 'state/auth_state.dart';
import 'state/settings_state.dart';

/// Start-up order:
///  1. bind the engine (needed before any plugin call),
///  2. initialise Firebase with the generated options,
///  3. hand over to the app, which decides which screen the person sees.
///
/// A Firebase failure is shown as a readable screen instead of a red error:
/// during setup the most common cause is a placeholder google-services.json.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (error) {
    runApp(_BootstrapErrorApp(message: error.toString()));
    return;
  }

  runApp(
    MultiProvider(
      providers: <SingleChildWidget>[
        ChangeNotifierProvider<AuthState>(
          create: (_) => AuthState(),
        ),
        ChangeNotifierProvider<SettingsState>(
          create: (_) => SettingsState()..load(),
        ),
      ],
      child: const TapInApp(),
    ),
  );
}

/// Shown only when Firebase itself could not start.
class _BootstrapErrorApp extends StatelessWidget {
  const _BootstrapErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(Icons.cloud_off, size: 40),
                Gaps.h16,
                const Text(
                  'TapIn could not connect to Firebase',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                Gaps.h8,
                const Text(
                  'The app needs a Firebase project. Run '
                  '"flutterfire configure" in the project folder and rebuild.',
                ),
                Gaps.h16,
                Text(
                  message,
                  style: const TextStyle(fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
