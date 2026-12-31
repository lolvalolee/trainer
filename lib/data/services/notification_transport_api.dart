import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/notification_transport.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/notification-transport/`.
///
/// The endpoint is paginated: the transports live in `results`. It is a
/// directory used by the private settings multi-select.
class NotificationTransportApi extends BaseApi {
  NotificationTransportApi({super.dio, super.baseUrl});

  static const String _path = '/api/notification-transport/';

  /// Loads all notification transports. Throws [AuthApiException] on failure.
  Future<List<NotificationTransport>> fetchTransports({
    required String accessToken,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(NotificationTransport.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.transportsLoadFailed'.tr());
    }
  }
}
