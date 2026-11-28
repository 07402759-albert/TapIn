import 'package:firebase_remote_config/firebase_remote_config.dart';

import '../core/constants.dart';

/// The two classroom rules the school can change without shipping a new build.
class RemoteConfigValues {
  const RemoteConfigValues({
    required this.qrValidMinutes,
    required this.lateAfterMinutes,
    required this.fetched,
    this.loadedAt,
  });

  /// How long a shown QR code stays valid.
  final int qrValidMinutes;

  /// Minutes after the session starts before a scan counts as Late.
  final int lateAfterMinutes;

  /// False when the values came from the built-in defaults or the cache only.
  final bool fetched;

  /// When the last fetch attempt finished; null for [fallback].
  final DateTime? loadedAt;

  static const RemoteConfigValues fallback = RemoteConfigValues(
    qrValidMinutes: AppConstants.rcQrValidMinutesDefault,
    lateAfterMinutes: AppConstants.rcLateAfterMinutesDefault,
    fetched: false,
  );
}

/// Fetches Remote Config once at start-up and exposes the two parameters.
///
/// Remote Config caches aggressively, which is the point: a bad classroom
/// connection must not change behaviour. The app therefore never blocks on a
/// fetch — it starts with the last known or default values and refreshes.
class RemoteConfigService {
  RemoteConfigService({FirebaseRemoteConfig? config})
      : _config = config ?? FirebaseRemoteConfig.instance;

  final FirebaseRemoteConfig _config;

  Future<RemoteConfigValues> load() async {
    await _config.setDefaults(<String, Object>{
      AppConstants.rcQrValidMinutesKey: AppConstants.rcQrValidMinutesDefault,
      AppConstants.rcLateAfterMinutesKey:
          AppConstants.rcLateAfterMinutesDefault,
    });

    bool fetched = false;
    try {
      await _config.setConfigSettings(
        RemoteConfigSettings(
          fetchTimeout: const Duration(seconds: 10),
          // One minute keeps a demo snappy while staying far below the
          // production recommendation of 12 hours.
          minimumFetchInterval: const Duration(minutes: 1),
        ),
      );
      fetched = await _config.fetchAndActivate();
    } catch (_) {
      // Offline, or Remote Config is not enabled in the project yet: keep the
      // cached values. Nothing on the classroom screens may fail because of it.
      fetched = false;
    }

    return RemoteConfigValues(
      qrValidMinutes: _clamp(
        _config.getInt(AppConstants.rcQrValidMinutesKey),
        AppConstants.rcQrValidMinutesDefault,
      ),
      lateAfterMinutes: _clamp(
        _config.getInt(AppConstants.rcLateAfterMinutesKey),
        AppConstants.rcLateAfterMinutesDefault,
      ),
      fetched: fetched,
      loadedAt: DateTime.now(),
    );
  }

  /// A console typo must not lock students out: values are kept inside a
  /// sensible range instead of trusted blindly.
  int _clamp(int value, int fallback) {
    if (value <= 0) {
      return fallback;
    }
    if (value > 120) {
      return 120;
    }
    return value;
  }
}
