import 'package:shared_preferences/shared_preferences.dart';

import '../services/version_api.dart';

/// Версія застосунку й бекенду, а також пам'ять про вже показане
/// попередження — щоб не нагадувати про ту саму розбіжність на кожному
/// запуску.
///
/// Версію фронтенду передаємо ззовні (`AppVersion.current`), а не читаємо
/// `pubspec.yaml` у рантаймі: файлу на пристрої немає, а окремий плагін заради
/// одного рядка не вартий залежності.
class VersionRepository {
  VersionRepository({required VersionApi api, required String appVersion})
      : _api = api,
        _appVersion = appVersion;

  /// Ключ пам'яті: яку розбіжність користувач уже бачив.
  ///
  /// Пишемо саме пару «фронт + бекенд»: після оновлення будь-якої зі сторін
  /// попередження покажеться знову, а для тієї самої — ні.
  static const _kSeen = 'version.mismatch_seen';

  final VersionApi _api;
  final String _appVersion;

  SharedPreferences? _prefs;

  /// Версія цього клієнта, оголошена в `pubspec.yaml`.
  String get appVersion => _appVersion;

  /// Версія бекенду. Поки не завантажено — `null`.
  String? _backendVersion;
  String? get backendVersion => _backendVersion;

  /// Тягне версію бекенду. Помилку не ковтає — рішення, що з нею робити,
  /// ухвалює виклик (на старті застосунку вона не критична).
  Future<String> load() async {
    final version = await _api.fetchVersion();
    _backendVersion = version;
    return version;
  }

  /// Чи версії розійшлися. Поки бекенд не відповів, розбіжності немає:
  /// «невідомо» і «не збігається» — різні речі, і лякати ними не можна.
  bool get isMismatch {
    final backend = _backendVersion;
    if (backend == null || backend.isEmpty) return false;
    return backend != _appVersion;
  }

  /// Чи про цю саму розбіжність уже показували попередження.
  Future<bool> wasMismatchShown() async {
    final prefs = await _prefsOrLoad();
    return prefs.getString(_kSeen) == _mismatchKey;
  }

  /// Запам'ятовує, що попередження про поточну розбіжність показано.
  Future<void> markMismatchShown() async {
    final prefs = await _prefsOrLoad();
    await prefs.setString(_kSeen, _mismatchKey);
  }

  /// Скидає пам'ять — щойно версії збіглися, старе попередження неактуальне.
  Future<void> clearMismatchShown() async {
    final prefs = await _prefsOrLoad();
    await prefs.remove(_kSeen);
  }

  String get _mismatchKey => '$_appVersion|${_backendVersion ?? ''}';

  Future<SharedPreferences> _prefsOrLoad() async =>
      _prefs ??= await SharedPreferences.getInstance();
}
