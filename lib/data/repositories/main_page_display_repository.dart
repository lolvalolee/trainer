import '../../domain/models/main_page_display_item.dart';
import '../services/main_page_display_api.dart';
import 'auth_repository.dart';
import 'content_type_repository.dart';

/// Джерело записів «показ на головній».
///
/// Токен бере з [AuthRepository] перед запитом, тож він завжди актуальний.
class MainPageDisplayRepository {
  MainPageDisplayRepository({
    required MainPageDisplayApi api,
    required AuthRepository auth,
    required ContentTypeRepository contentTypes,
  })  : _api = api,
        _auth = auth,
        _contentTypes = contentTypes;

  final MainPageDisplayApi _api;
  final AuthRepository _auth;
  final ContentTypeRepository _contentTypes;

  Future<List<MainPageDisplayItem>> fetchItems() {
    final token = _auth.tokenOrThrow;
    return _api.fetchItems(accessToken: token);
  }

  /// Додає обʼєкт на головну за `contentTypeId` + `objectId`.
  Future<void> assign({
    required int contentTypeId,
    required int objectId,
  }) {
    final token = _auth.tokenOrThrow;
    return _api.assign(
      accessToken: token,
      contentTypeId: contentTypeId,
      objectId: objectId,
    );
  }

  /// Те саме, але тип контенту задано **назвою** (напр. `PointType`).
  ///
  /// `contentTypeName` — технічна назва з довідника `content_type`
  /// (пор. `PointType.verboseName`). Повертає `false`, якщо довідник ще не
  /// завантажено або такого типу немає — екран лише покаже повідомлення.
  ///
  /// Так екрани не повторюють `idByName` + виклик власними руками.
  /// Додає обʼєкт на головну за імʼям типу контенту.
  ///
  /// [contentTypeName] — `verbose_name` моделі (`RegularEvent.verboseName`).
  /// Якщо типу немає у довіднику — кидає [StateError] з текстом, щоб виклик
  /// показав причину, а не мовчав `false`.
  Future<void> assignByName({
    required String contentTypeName,
    required int objectId,
  }) async {
    final contentTypeId = _contentTypes.idByName(contentTypeName);
    if (contentTypeId == null) {
      throw StateError(
        'Довідник типів контенту не містить «$contentTypeName»',
      );
    }
    await assign(contentTypeId: contentTypeId, objectId: objectId);
  }
}
