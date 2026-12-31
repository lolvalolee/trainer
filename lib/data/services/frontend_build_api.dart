import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `POST /api/private-settings/frontend-build/`.
///
/// The endpoint starts a Celery task that builds the user's frontend fork. It
/// answers `202 {'status': 'started', 'nickname': ...}`; on failure the server
/// returns `400 {'detail': ...}`.
class FrontendBuildApi extends BaseApi {
  FrontendBuildApi({super.dio, super.baseUrl});

  static const String _path = '/api/private-settings/frontend-build/';

  /// Starts the fork build. Throws [AuthApiException] on failure — the
  /// server's `detail` is the message.
  Future<void> startBuild({required String accessToken}) async {
    try {
      await dio.post<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.buildStartFailed'.tr());
    }
  }
}
