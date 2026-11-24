import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/content_type.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// A wrapper over `GET /api/content-type/`.
///
/// The server returns a flat array of types (no pagination). It is needed to
/// find a `content_type_id` by name — the link of a comment to an object.
class ContentTypeApi extends BaseApi {
  ContentTypeApi({super.dio, super.baseUrl});

  static const String _path = '/api/content-type/';

  /// Loads all content types. Throws [AuthApiException] on failure.
  Future<List<ContentType>> fetchContentTypes({
    required String accessToken,
  }) async {
    try {
      final response = await dio.get<List<dynamic>>(
        url(_path),
        options: Options(
          headers: {'Authorization': 'Bearer $accessToken'},
        ),
      );

      return asMapList(response.data).map(ContentType.fromJson).toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.contentTypesLoadFailed'.tr());
    }
  }
}
