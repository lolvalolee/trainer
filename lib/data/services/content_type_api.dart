import 'package:dio/dio.dart';

import '../../domain/models/content_type.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `GET /api/content-type/`.
///
/// Сервер віддає плаский масив типів (без пагінації). Потрібен, щоб знайти
/// `content_type_id` за назвою — це привʼязка коментаря до обʼєкта.
class ContentTypeApi {
  ContentTypeApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/content-type/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує всі типи контенту. Кидає [AuthApiException] при невдачі.
  Future<List<ContentType>> fetchContentTypes({
    required String accessToken,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data).map(ContentType.fromJson).toList();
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
        return 'Не вдалося завантажити типи контенту';
    }
  }
}
