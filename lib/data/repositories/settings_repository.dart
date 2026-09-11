import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';

/// Налаштування застосунку на пристрої.
///
/// Окремий репозиторій: налаштування живуть довше за будь-який екран і
/// потрібні всьому застосунку.
class SettingsRepository {
  static const _kDarkMode = 'darkMode';

  SharedPreferences? _prefs;
  AppSettings _current = const AppSettings.defaults();

  final _controller = StreamController<AppSettings>.broadcast();

  /// Останнє опубліковане значення. Читати безпечно ще до [load] — це те, що
  /// побачив би свіжий встановлений застосунок.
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

