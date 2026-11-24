import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';

/// The app settings on the device.
///
/// A separate repository: the settings outlive any screen and the whole app
/// needs them.
class SettingsRepository {
  static const _kDarkMode = 'darkMode';

  SharedPreferences? _prefs;
  AppSettings _current = const AppSettings.defaults();

  final _controller = StreamController<AppSettings>.broadcast();

  /// The last published value. Reading it before [load] is safe — it is what a
  /// freshly installed app would see.
  AppSettings get current => _current;

  Stream<AppSettings> get changes => _controller.stream;

  Future<void> load() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    _publish(AppSettings(darkMode: prefs.getBool(_kDarkMode) ?? false));
  }

  Future<void> setDarkMode(bool value) async {
    await _prefs?.setBool(_kDarkMode, value);
    _publish(_current.copyWith(darkMode: value));
  }

  void _publish(AppSettings next) {
    _current = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  Future<void> dispose() => _controller.close();
}
