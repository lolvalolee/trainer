import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/point_record.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `/api/point-record/`.
///
/// Погашення нагороди — це **рух балів**: створюємо запис з типом нагород і
/// сумою. Окремих ендпоінтів «claim» немає.
class PointRecordApi extends BaseApi {
  PointRecordApi({super.dio, super.baseUrl});

  static const String _path = '/api/point-record/';

  /// Створює рух балів (`POST /api/point-record/`).
  ///
  /// [pointTypeId] — тип нагород, [record] — сума списання.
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
