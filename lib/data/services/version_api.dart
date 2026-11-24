import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import 'api_error.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/version/`.
///
/// Returns the backend version as a string: `{"version": "0.0.1"}`. It is
/// needed to compare it with the frontend version (`pubspec.yaml`) and warn
/// about a mismatch — old clients break silently against a new API, and
/// without the warning that looks like a random bug.
class VersionApi extends BaseApi {
  /// This endpoint needs no authorisation, so `dio` goes **without** the token
  /// interceptor ([BaseApi.withNoAuthGuard]): a 401 here (a proxy, an old
  /// backend, a wrong route) must neither wipe the tokens nor lead to the
  /// "session expired" screen.
  VersionApi({super.dio, super.baseUrl}) : super.withNoAuthGuard();

  static const String _path = '/api/version/';

  /// Loads the backend version. Throws [VersionApiException] on failure.
  ///
  /// A 401 is a failure too, but a **local** one with no consequences: no
  /// token signal hangs on this `dio`, the tokens are not wiped, the screen
  /// does not change. An ordinary exception goes up, and the app's start-up
  /// already knows how to swallow it.
  Future<String> fetchVersion() async {
    try {
      final response = await dio.get<dynamic>(url(_path));

      final data = response.data;
      if (data is Map && data['version'] is String) {
        return data['version'] as String;
      }

      throw VersionApiException('apiError.versionFailed'.tr());
    } on DioException catch (e) {
      throw VersionApiException(
        apiErrorMessage(e, what: 'apiError.versionFailed'.tr()),
      );
    }
  }
}

/// A failed backend version request with ready-to-show text.
class VersionApiException implements Exception {
  VersionApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
