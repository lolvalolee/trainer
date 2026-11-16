import 'package:dio/dio.dart';

import '../../domain/models/reward_point_price.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/reward-point-price/`.
///
/// Список фільтруємо **query-параметром** `?reward=<id>` — окремого
/// вкладеного шляху `/reward/<id>/reward-price/` немає й не треба.
class RewardPointPriceApi extends BaseApi {
  RewardPointPriceApi({super.dio, super.baseUrl});

  static const String _path = '/api/reward-point-price/';

  /// Ціни нагороди [rewardId] (`GET /api/reward-point-price/?reward=<id>`).
  Future<List<RewardPointPrice>> fetchPrices({
    required String accessToken,
    required int rewardId,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        queryParameters: {'reward': rewardId},
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return [
        for (final item in asMapList(response.data?['results']))
          RewardPointPrice.fromJson(item),
      ];
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося завантажити ціни');
    }
  }

  /// Додає ціну до нагороди (`POST /api/reward-point-price/`).
  Future<RewardPointPrice> createPrice({
    required String accessToken,
    required int rewardId,
    required int pointTypeId,
    required double price,
    Map<String, dynamic> extraData = const {},
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'reward': rewardId,
          'point_type': pointTypeId,
          'price': price,
          'extra_data': extraData,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув ціну');
      }
      return RewardPointPrice.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося додати ціну');
    }
  }

  /// Оновлює ціну (`PUT /api/reward-point-price/<pk>/`).
  Future<RewardPointPrice> updatePrice({
    required String accessToken,
    required int pk,
    required int rewardId,
    required int pointTypeId,
    required double price,
    Map<String, dynamic> extraData = const {},
  }) async {
    try {
      final response = await dio.put<Map<String, dynamic>>(
        '${url(_path)}$pk/',
        data: {
          'reward': rewardId,
          'point_type': pointTypeId,
          'price': price,
          'extra_data': extraData,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw const AuthApiException('Сервер не повернув ціну');
      }
      return RewardPointPrice.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Не вдалося оновити ціну');
    }
  }

  /// Видаляє ціну (`DELETE /api/reward-point-price/<pk>/`).
  Future<void> deletePrice({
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
      throw apiException(e, what: 'Не вдалося видалити ціну');
    }
  }
}
