import '../../domain/models/private_settings.dart';
import '../services/private_settings_api.dart';
import 'auth_repository.dart';

/// Джерело приватних налаштувань.
///
/// Не зберігає токен самостійно — бере його з [AuthRepository] перед запитом,
/// тож токен завжди актуальний.
class PrivateSettingsRepository {
  PrivateSettingsRepository({
    required PrivateSettingsApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final PrivateSettingsApi _api;
  final AuthRepository _auth;

  String get _token {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }

  Future<PrivateSettings> fetchSettings() =>
      _api.fetchSettings(accessToken: _token);

  Future<PrivateSettings> updateSettings({required String handlerRepo}) =>
      _api.updateSettings(accessToken: _token, handlerRepo: handlerRepo);
}
