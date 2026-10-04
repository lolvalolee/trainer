import 'package:dio/dio.dart';

import '../../domain/models/regular_event.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/regular-event/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться.
class RegularEventApi {
  RegularEventApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/regular-event/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку регулярних подій.
  ///
  /// Пагінацію поки не проходимо: беремо лише `results` першої сторінки.
  /// Кидає [AuthApiException] при будь-якій невдачі.
  Future<List<RegularEvent>> fetchEvents({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(RegularEvent.fromJson)
          .toList();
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
        return 'Не вдалося завантажити регулярні події';
    }
  }
}
