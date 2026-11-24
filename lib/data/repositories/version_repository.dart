import 'package:shared_preferences/shared_preferences.dart';

import '../services/version_api.dart';

/// The app and backend versions, plus the memory of the warning already shown —
/// so the same mismatch is not repeated on every launch.
///
/// The frontend version is passed in from outside (`AppVersion.current`) rather
/// than read from `pubspec.yaml` at runtime: there is no such file on a device,
/// and a separate plugin for one line is not worth a dependency.
class VersionRepository {
  VersionRepository({required VersionApi api, required String appVersion})
      : _api = api,
        _appVersion = appVersion;

  /// The memory key: which mismatch the user has already seen.
  ///
  /// The "frontend + backend" pair is stored: after an update on either side
  /// the warning shows again, while for the same pair it does not.
  static const _kSeen = 'version.mismatch_seen';

  final VersionApi _api;
  final String _appVersion;

  SharedPreferences? _prefs;

  /// This client's version, as declared in `pubspec.yaml`.
  String get appVersion => _appVersion;

  /// The backend version. `null` until it is loaded.
  String? _backendVersion;
  String? get backendVersion => _backendVersion;

  /// Pulls the backend version. It does not swallow the error — the caller
  /// decides what to do with it (it is not critical at app start-up).
  Future<String> load() async {
    final version = await _api.fetchVersion();
    _backendVersion = version;
    return version;
  }

  /// Whether the versions differ. Until the backend answers there is no
  /// mismatch: "unknown" and "different" are not the same thing, and the user
  /// must not be alarmed by the former.
  bool get isMismatch {
    final backend = _backendVersion;
    if (backend == null || backend.isEmpty) return false;
    return backend != _appVersion;
  }

  /// Whether the warning about this very mismatch has already been shown.
  Future<bool> wasMismatchShown() async {
    final prefs = await _prefsOrLoad();
    return prefs.getString(_kSeen) == _mismatchKey;
  }

  /// Remembers that the warning about the current mismatch has been shown.
  Future<void> markMismatchShown() async {
    final prefs = await _prefsOrLoad();
    await prefs.setString(_kSeen, _mismatchKey);
  }

  /// Clears the memory — once the versions match, the old warning is stale.
  Future<void> clearMismatchShown() async {
    final prefs = await _prefsOrLoad();
    await prefs.remove(_kSeen);
  }

  String get _mismatchKey => '$_appVersion|${_backendVersion ?? ''}';

  Future<SharedPreferences> _prefsOrLoad() async =>
      _prefs ??= await SharedPreferences.getInstance();
}
