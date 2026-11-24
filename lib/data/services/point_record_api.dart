import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/point_record.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `/api/point-record/`.
///
/// Claiming a reward is a **points movement**: a record is created with the
/// reward type and the amount. There are no separate "claim" endpoints.
class PointRecordApi extends BaseApi {
  PointRecordApi({super.dio, super.baseUrl});

  static const String _path = '/api/point-record/';

  /// Creates a points movement (`POST /api/point-record/`).
  ///
  /// [pointTypeId] is the reward type, [record] the amount written off.
  Future<PointRecord> createRecord({
    required String accessToken,
    required int pointTypeId,
    required double record,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'point_type': pointTypeId,
          'record': record,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.requestFailed'.tr());
      }
      return PointRecord.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.pointsWriteOffFailed'.tr());
    }
  }
}
