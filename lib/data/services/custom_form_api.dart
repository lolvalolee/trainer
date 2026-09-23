import 'package:dio/dio.dart';

import '../../domain/models/custom_form.dart';
import '../../utils/json.dart';
import 'auth_api.dart';

/// Обгортка над `/api/custom-form/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться.
class CustomFormApi {
  CustomFormApi({Dio? dio, String? baseUrl})
      : _dio = dio ?? Dio(),
        _baseUrl = baseUrl ?? AuthApi.defaultBaseUrl;

  static const String _path = '/api/custom-form/';

  final Dio _dio;
  final String _baseUrl;

  /// Завантажує першу сторінку списку форм (беремо лише `results`).
  Future<List<CustomForm>> fetchForms({required String accessToken}) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '$_baseUrl$_path',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(CustomForm.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Створює форму (`POST /api/custom-form/`).
  ///
  /// `name` — обʼєкт `{ "value": ..., "keys": [...] }`, як і в GET;
  /// `custom_form_items` — вкладений список визначень полів.
  Future<CustomForm> createForm({
    required String accessToken,
    required String value,
    required List<String> keys,
    required List<CustomFormItem> items,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '$_baseUrl$_path',
        data: {
          'name': {'value': value, 'keys': keys},
          'custom_form_items': [for (final item in items) item.toJson()],
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Порожня відповідь сервера');
      }
      return CustomForm.fromJson(data);
    } on DioException catch (e) {
      throw AuthApiException(_messageFor(e));
    }
  }

  /// Видаляє форму (`DELETE /api/custom-form/{id}/`).
  Future<void> deleteForm({
    required String accessToken,
    required int id,
  }) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        '$_baseUrl$_path$id/',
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
        return 'Не вдалося завантажити форми';
    }
  }
}
