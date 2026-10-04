import '../../domain/models/regular_event.dart';
import '../services/regular_event_api.dart';
import 'auth_repository.dart';

/// Джерело регулярних подій користувача.
///
/// Токен бере з [AuthRepository] перед запитом, тож він завжди актуальний.
class RegularEventRepository {
  RegularEventRepository({
    required RegularEventApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final RegularEventApi _api;
  final AuthRepository _auth;

  Future<List<RegularEvent>> fetchEvents() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchEvents(accessToken: token);
  }
}
