import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/private_settings.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET/POST /api/private-settings/`.
///
/// There is only one record per user, so there is no `id` here and no creating
/// or deleting — reading and editing only.
class PrivateSettingsApi extends BaseApi {
  PrivateSettingsApi({super.dio, super.baseUrl});

  static const String _path = '/api/private-settings/';

  /// Loads the private settings of the current user.
  Future<PrivateSettings> fetchSettings({required String accessToken}) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return PrivateSettings.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.privateSettingsRequestFailed'.tr());
    }
  }

  /// Saves the changes (POST). Returns the updated record from the server.
  ///
  /// `notificationTransport` is the list of chosen transport ids — an empty
  /// list clears the choice. `frontendFork` is sent as is: `null` clears it,
  /// an absent value is not sent at all.
  Future<PrivateSettings> updateSettings({
    required String accessToken,
    required String handlerRepo,
    required List<int> notificationTransport,
    String? frontendFork,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        url(_path),
        data: {
          'handler_repo': handlerRepo,
          'notification_transport': notificationTransport,
          if (frontendFork != null) 'frontend_fork': frontendFork,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );
      final data = response.data;
      if (data == null) {
        throw AuthApiException('apiError.emptyResponse'.tr());
      }
      return PrivateSettings.fromJson(data);
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.privateSettingsRequestFailed'.tr());
    }
  }
}
