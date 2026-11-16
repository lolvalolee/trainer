import 'package:dio/dio.dart';

import '../../domain/models/localized_value.dart';
import '../../domain/models/point_type.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/point-type/`.
///
/// Сервер віддає пагінований список, беремо `results`. `total_amount`
/// обчислюється сервером і у формі відсутнє — назад його не надсилаємо.
class PointTypeApi extends BaseApi {
  PointTypeApi({super.dio, super.baseUrl});

  static const String _path = '/api/point-type/';

  /// Завантажує першу сторінку типів нагород.
  Future<List<PointType>> fetchPointTypes({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return [
        for (final item in asMapList(response.data?['results']))
          PointType.fromJson(item),
      ];
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося завантажити типи нагород');
    }
  }

  /// Створює тип нагороди (`POST /api/point-type/`).
  ///
  /// [name] — готовий `{value, keys}` (зашифрований, якщо вибрані ключі).
  /// [extraData] — довільні поля; порожній словник усе одно надсилаємо.
  Future<PointType> createPointType({
    required String accessToken,
    required LocalizedValue name,
    Map<String, dynamic> extraData = const {},
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {'name': name.toJson(), 'extra_data': extraData},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув тип нагороди');
      }
      return PointType.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося створити тип нагороди');
    }
  }

  /// Оновлює тип нагороди (`PUT /api/point-type/<pk>/`).
  ///
  /// `total_amount` не надсилаємо — його веде сервер.
  Future<PointType> updatePointType({
    required String accessToken,
    required int pk,
    required LocalizedValue name,
    Map<String, dynamic> extraData = const {},
  }) async {
    try {
      final response = await dio.put<Map<String, dynamic>>(
        '${url(_path)}$pk/',
        data: {'name': name.toJson(), 'extra_data': extraData},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув тип нагороди');
      }
      return PointType.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося оновити тип нагороди');
    }
  }

  /// Видаляє тип нагороди (`DELETE /api/point-type/<pk>/`).
  Future<void> deletePointType({
    required String accessToken,
    required int pk,
  }) async {
    try {
      await dio.delete<void>(
        '${url(_path)}$pk/',
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося видалити тип нагороди');
    }
  }
}
