import 'package:dio/dio.dart';

import '../../domain/models/localized_value.dart';
import '../../domain/models/reward.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/reward/`.
///
/// Сервер віддає пагінований список, беремо `results`.
class RewardApi extends BaseApi {
  RewardApi({super.dio, super.baseUrl});

  static const String _path = '/api/reward/';

  /// Завантажує першу сторінку нагород.
  Future<List<Reward>> fetchRewards({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return [
        for (final item in asMapList(response.data?['results']))
          Reward.fromJson(item),
      ];
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося завантажити нагороди');
    }
  }

  /// Створює нагороду (`POST /api/reward/`).
  ///
  /// [name] — готовий `{value, keys}` (зашифрований, якщо вибрані ключі).
  Future<Reward> createReward({
    required String accessToken,
    required LocalizedValue name,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {'name': name.toJson()},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув нагороду');
      }
      return Reward.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося створити нагороду');
    }
  }

  /// Оновлює нагороду (`PUT /api/reward/<pk>/`).
  Future<Reward> updateReward({
    required String accessToken,
    required int pk,
    required LocalizedValue name,
  }) async {
    try {
      final response = await dio.put<Map<String, dynamic>>(
        '${url(_path)}$pk/',
        data: {'name': name.toJson()},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув нагороду');
      }
      return Reward.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося оновити нагороду');
    }
  }

  /// Видаляє нагороду (`DELETE /api/reward/<pk>/`).
  Future<void> deleteReward({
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
      throw apiException(e, what: 'Не вдалося видалити нагороду');
    }
  }
}
