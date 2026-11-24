import 'package:dio/dio.dart';

import '../../domain/models/localized_value.dart';
import '../../domain/models/point_type.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `/api/point-type/`.
///
/// The server returns a paginated list; the `results` are used. `total_amount` is
/// computed by the server and has no field in the form, so it is never sent
/// back.
class PointTypeApi extends BaseApi {
  PointTypeApi({super.dio, super.baseUrl});

  static const String _path = '/api/point-type/';

  /// Loads the first page of point types.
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
      throw apiException(e, what: 'Could not load the point types');
    }
  }

  /// Creates a point type (`POST /api/point-type/`).
  ///
  /// [name] is a ready `{value, keys}` (encrypted when keys are chosen).
  /// [extraData] holds the free-form fields; an empty map is sent anyway.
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
        throw const AuthApiException('The server returned no point type');
      }
      return PointType.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not create the point type');
    }
  }

  /// Updates a point type (`PUT /api/point-type/<pk>/`).
  ///
  /// `total_amount` is not sent — the server maintains it.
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
        throw const AuthApiException('The server returned no point type');
      }
      return PointType.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'Could not update the point type');
    }
  }

  /// Deletes a point type (`DELETE /api/point-type/<pk>/`).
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
      throw apiException(e, what: 'Could not delete the point type');
    }
  }
}
