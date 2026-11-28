import 'package:flutter/foundation.dart';

import '../services/remote_config_service.dart';

/// Remote Config values, loaded once at start-up and refreshable on demand.
///
/// The teacher's session screen reads the QR validity from here and the
/// student's scan screen reads it too, so both sides always agree on the rule.
class SettingsState extends ChangeNotifier {
  SettingsState({RemoteConfigService? service})
      : _service = service ?? RemoteConfigService();

  final RemoteConfigService _service;

  RemoteConfigValues _values = RemoteConfigValues.fallback;
  bool _loading = true;
  String? _error;

  RemoteConfigValues get values => _values;
  bool get loading => _loading;
  String? get error => _error;

  int get qrValidMinutes => _values.qrValidMinutes;
  int get lateAfterMinutes => _values.lateAfterMinutes;

  Future<void> load() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _values = await _service.load();
    } catch (_) {
      // The built-in defaults are still usable, so this is a soft failure: the
      // classroom screens keep working with the saved numbers.
      _error = 'Could not refresh the classroom rules from Firebase. '
          'Using the saved values.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
