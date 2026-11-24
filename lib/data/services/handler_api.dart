import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/handler.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/handler/`.
///
/// The endpoint is protected — an `access` token is required. The server returns
/// a paginated list; `results` is taken.
class HandlerApi extends BaseApi {
  HandlerApi({super.dio, super.baseUrl});

  static const String _path = '/api/handler/';

  /// The list of available handler scripts.
  ///
  /// [search] is a search string: the server filters by name (`name`),
  /// case-insensitively, by substring. Empty — no filter.
  ///
  /// Throws [AuthApiException] on any failure.
  Future<List<Handler>> fetchHandlers({
    required String accessToken,
    String? search,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        url(_path),
        queryParameters: {
          if (search != null && search.isNotEmpty) 'search': search,
        },
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data?['results'])
          .map(Handler.fromJson)
          .toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.scriptsLoadFailed'.tr());
    }
  }
}
