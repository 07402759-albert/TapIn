import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';

/// First screen while Firebase decides whether someone is already signed in.
/// It also gives the app a moment to look intentional instead of flashing the
/// login form at a signed-in teacher.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.qr_code_scanner,
                color: Colors.white,
                size: 44,
              ),
            ),
            Gaps.h24,
            Text(
              AppConstants.appName,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: scheme.onSurface,
              ),
            ),
            Gaps.h8,
            Text(
              AppConstants.appTagline,
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
            Gaps.h32,
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4),
            ),
          ],
        ),
      ),
    );
  }
}
