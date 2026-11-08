import 'package:dio/dio.dart';

import '../../domain/models/custom_form.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/custom-form/`.
///
/// Ендпоінт захищений — потрібен `access`-токен у заголовку `Authorization`.
/// Токен приходить готовим аргументом: api-шар не знає, звідки він береться.
class CustomFormApi extends BaseApi {
  CustomFormApi({super.dio, super.baseUrl});

  static const String _path = '/api/custom-form/';

  /// Завантажує першу сторінку списку форм (беремо лише `results`).
  Future<List<CustomForm>> fetchForms({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(CustomForm.fromJson)
          .toList();
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити форми'));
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
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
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
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити форми'));
    }
  }

  /// Видаляє форму (`DELETE /api/custom-form/{id}/`).
  Future<void> deleteForm({
    required String accessToken,
    required int id,
  }) async {
    try {
      await dio.delete<Map<String, dynamic>>(
        '${url(_path)}$id/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити форми'));
    }
  }

}
