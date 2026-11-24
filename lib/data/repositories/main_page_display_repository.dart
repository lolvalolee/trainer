import '../../domain/models/main_page_display_item.dart';
import '../services/main_page_display_api.dart';
import 'auth_repository.dart';
import 'content_type_repository.dart';

/// The source of the "show on the main page" entries.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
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

  /// Puts an object on the main page by `contentTypeId` + `objectId`.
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

  /// The same, but the content type is given by its **name** (e.g.
  /// `PointType`).
  ///
  /// The type is looked up in the shared content type directory through
  /// [contentTypeName] — the model's `verbose_name`
  /// (`RegularEvent.verboseName`, cf. `PointType.verboseName`). Looking it up
  /// here saves the screens from repeating `idByName` and then calling
  /// [assign] by hand.
  ///
  /// When the type is not in the directory a [StateError] is thrown with the
  /// reason in its text, so the caller shows it instead of silently doing
  /// nothing.
  Future<void> assignByName({
    required String contentTypeName,
    required int objectId,
  }) async {
    final contentTypeId = _contentTypes.idByName(contentTypeName);
    if (contentTypeId == null) {
      throw StateError(
        'The content type directory has no "$contentTypeName"',
      );
    }
    await assign(contentTypeId: contentTypeId, objectId: objectId);
  }
}
