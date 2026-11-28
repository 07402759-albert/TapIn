import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/app_user.dart';
import '../../services/attendance_service.dart';
import '../../state/auth_state.dart';
import '../../state/scan_state.dart';
import '../../state/settings_state.dart';
import 'scan_result_sheet.dart';

/// Camera screen. The heavy lifting (is this code real, is it fresh, is the
/// session open, am I late) happens in AttendanceService via ScanState, so this
/// widget only moves pixels and shows the answer.
///
/// The Remote Config values are read once, when the screen opens: a scan is a
/// two-second interaction, so re-fetching them mid-scan would only add latency.
class ScanScreen extends StatelessWidget {
  const ScanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppUser? student = context.watch<AuthState>().user;
    if (student == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final SettingsState settings = context.watch<SettingsState>();
    return ChangeNotifierProvider<ScanState>(
      create: (_) => ScanState(
        student: student,
        qrValidMinutes: settings.qrValidMinutes,
        lateAfterMinutes: settings.lateAfterMinutes,
      ),
      child: const _ScanView(),
    );
  }
}

class _ScanView extends StatefulWidget {
  const _ScanView();

  @override
  State<_ScanView> createState() => _ScanViewState();
}

class _ScanViewState extends State<_ScanView> {
  late final MobileScannerController _controller;
  bool _handling = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
      // noDuplicates would ignore the same code after "Scan again" (it stays
      // the same for 10 s); repeat detections are already dropped by _handling.
      detectionSpeed: DetectionSpeed.normal,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling) {
      return;
    }
    final String? raw =
        capture.barcodes.isEmpty ? null : capture.barcodes.first.rawValue;
    if (raw == null || raw.isEmpty) {
      return;
    }
    _handling = true;
    final ScanState state = context.read<ScanState>();
    await _controller.stop();
    await state.submit(raw);

    if (!mounted) {
      return;
    }
    final ScanResult? result = state.result;
    if (result == null) {
      _handling = false;
      await _controller.start();
      return;
    }

    final bool scanAgain = await showScanResultSheet(context, result);
    if (!mounted) {
      return;
    }
    state.reset();
    if (scanAgain) {
      _handling = false;
      await _controller.start();
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ScanState state = context.watch<ScanState>();
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Scan the code'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Torch',
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
        ],
      ),
      body: Stack(
        children: <Widget>[
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (BuildContext context, MobileScannerException error,
                Widget? child) {
              return _CameraProblem(message: error.errorDetails?.message);
            },
          ),
          IgnorePointer(
            child: Center(
              child: Container(
                width: 250,
                height: 250,
                decoration: BoxDecoration(
                  border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85), width: 3),
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.black.withValues(alpha: 0.0),
                    Colors.black.withValues(alpha: 0.75),
                  ],
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  if (state.processing)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  Text(
                    state.processing
                        ? 'Checking the code…'
                        : 'Hold the code inside the square',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Gaps.h8,
                  Text(
                    'The code changes every few seconds, so a photo of an old '
                    'code will not work.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (state.processing)
            Positioned.fill(
              child: ColoredBox(color: Colors.black.withValues(alpha: 0.25)),
            ),
          Positioned(
            top: 12,
            left: 20,
            right: 20,
            child: Row(
              children: <Widget>[
                Icon(Icons.person_outline, size: 14, color: scheme.onPrimary),
                Gaps.w8,
                Expanded(
                  child: Text(
                    _signedInAs(context),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _signedInAs(BuildContext context) {
    final AppUser? user = context.read<AuthState>().user;
    if (user == null) {
      return 'Not signed in';
    }
    return user.studentNumber == null
        ? 'Signed in as ${user.name}'
        : 'Signed in as ${user.name} · ${user.studentNumber}';
  }
}

class _CameraProblem extends StatelessWidget {
  const _CameraProblem({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Icon(Icons.no_photography_outlined,
                  color: Colors.white70, size: 36),
              Gaps.h16,
              const Text(
                'The camera did not start',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Gaps.h8,
              Text(
                message ??
                    'Allow camera access for TapIn in the phone settings, then '
                        'open this screen again.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
