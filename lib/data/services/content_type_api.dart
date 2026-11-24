import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/content_type.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET /api/content-type/`.
///
/// Сервер віддає плаский масив типів (без пагінації). Потрібен, щоб знайти
/// `content_type_id` за назвою — це привʼязка коментаря до обʼєкта.
class ContentTypeApi extends BaseApi {
  ContentTypeApi({super.dio, super.baseUrl});

  static const String _path = '/api/content-type/';

  /// Завантажує всі типи контенту. Кидає [AuthApiException] при невдачі.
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
