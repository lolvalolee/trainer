import 'package:dio/dio.dart';

import '../../domain/models/main_page_display_item.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/main-page-display/` і `POST /api/dashboard/assign/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться.
class MainPageDisplayApi {
  MainPageDisplayApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/main-page-display/';
  static const String _assignPath = '/api/dashboard/assign/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку «показ на головній».
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<MainPageDisplayItem>> fetchItems({
    required String accessToken,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(MainPageDisplayItem.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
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
      await _dio.post<void>(
        '$_baseUrl$_assignPath',
        data: {'content_type_id': contentTypeId, 'object_id': objectId},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  String _messageFor(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['detail'] is String) {
      return data['detail'] as String;
    }
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return 'Сервер не відповідає. Перевірте зʼєднання';
      case DioExceptionType.connectionError:
        return 'Не вдалося зʼєднатися з сервером';
      default:
        return 'Не вдалося завантажити головну';
    }
  }
}
