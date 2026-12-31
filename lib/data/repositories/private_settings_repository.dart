import '../../domain/models/private_settings.dart';
import '../services/private_settings_api.dart';
import 'auth_repository.dart';

/// The source of the private settings.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class PrivateSettingsRepository {
  PrivateSettingsRepository({
    required PrivateSettingsApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final PrivateSettingsApi _api;
  final AuthRepository _auth;

  Future<PrivateSettings> fetchSettings() =>
      _api.fetchSettings(accessToken: _auth.tokenOrThrow);

  Future<PrivateSettings> updateSettings({
    required String handlerRepo,
    required List<int> notificationTransport,
    String? frontendFork,
  }) =>
      _api.updateSettings(
        accessToken: _auth.tokenOrThrow,
        handlerRepo: handlerRepo,
        notificationTransport: notificationTransport,
        frontendFork: frontendFork,
      );
}
