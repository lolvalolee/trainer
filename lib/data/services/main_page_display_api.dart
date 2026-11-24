import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/main_page_display_item.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET /api/main-page-display/` і `POST /api/dashboard/assign/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться.
class MainPageDisplayApi extends BaseApi {
  MainPageDisplayApi({super.dio, super.baseUrl});

  static const String _path = '/api/main-page-display/';
  static const String _assignPath = '/api/dashboard/assign/';

  /// Завантажує першу сторінку списку «показ на головній».
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  /// Кидає [AuthApiException] при будь-якій невдачі.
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

  /// Додає обʼєкт на головну (`POST /api/dashboard/assign/`).
  ///
  /// `contentTypeId` — id типу контенту (напр. `RegularEvent`),
  /// `objectId` — id самого обʼєкта. Кидає [AuthApiException] при невдачі.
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
