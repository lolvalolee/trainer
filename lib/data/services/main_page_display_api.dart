import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/main_page_display_item.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/main-page-display/` and
/// `POST /api/dashboard/assign/`.
///
/// The endpoint is protected — an `access` token in the `Authorization` header
/// is required. The token arrives as a ready argument: the api layer does not
/// know where it comes from.
class MainPageDisplayApi extends BaseApi {
  MainPageDisplayApi({super.dio, super.baseUrl});

  static const String _path = '/api/main-page-display/';
  static const String _assignPath = '/api/dashboard/assign/';

  /// Loads the first page of the "show on the main page" list.
  ///
  /// Pagination is not walked yet: only the first page's `results` are taken.
  /// Throws [AuthApiException] on any failure.
  Future<List<MainPageDisplayItem>> fetchItems({
    required String accessToken,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(MainPageDisplayItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.dashboardLoadFailed'.tr());
    }
  }

  /// Puts an object on the main page (`POST /api/dashboard/assign/`).
  ///
  /// `contentTypeId` is the content type id (e.g. `RegularEvent`), `objectId`
  /// the object's own id. Throws [AuthApiException] on failure.
  Future<void> assign({
    required String accessToken,
    required int contentTypeId,
    required int objectId,
  }) async {
    try {
      await dio.post<void>(
        '$baseUrl$_assignPath',
        data: {'content_type_id': contentTypeId, 'object_id': objectId},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.dashboardLoadFailed'.tr());
    }
  }
}
