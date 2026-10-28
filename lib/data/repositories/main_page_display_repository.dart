import '../../domain/models/main_page_display_item.dart';
import '../services/main_page_display_api.dart';
import 'auth_repository.dart';

/// Джерело записів «показ на головній».
///
/// Токен бере з [AuthRepository] перед запитом, тож він завжди актуальний.
class MainPageDisplayRepository {
  MainPageDisplayRepository({
    required MainPageDisplayApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final MainPageDisplayApi _api;
  final AuthRepository _auth;

  Future<List<MainPageDisplayItem>> fetchItems() {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.fetchItems(accessToken: token);
  }

  /// Додає обʼєкт на головну за `contentTypeId` + `objectId`.
  Future<void> assign({
    required int contentTypeId,
    required int objectId,
  }) {
    final token = _auth.current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return _api.assign(
      accessToken: token,
      contentTypeId: contentTypeId,
      objectId: objectId,
    );
  }
}
