import 'package:dio/dio.dart';

import '../../domain/models/handler.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/handler/`.
///
/// Ендпоінт захищений — потрібен `access`-токен. Сервер віддає пагінований
/// список, беремо `results`.
class HandlerApi {
  HandlerApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/handler/';

  final Dio _dio;
  final String _baseUrl;

  /// Список доступних скриптів-обробників.
  ///
  /// [search] — рядок пошуку: сервер фільтрує за назвою (`name`),
  /// регістронезалежно, по підрядку. Порожній — без фільтра.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<Handler>> fetchHandlers({
    required String accessToken,
    String? search,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        queryParameters: {
          if (search != null && search.isNotEmpty) 'search': search,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results']).map(Handler.fromJson).toList();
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
        return 'Не вдалося завантажити скрипти';
    }
  }
}
