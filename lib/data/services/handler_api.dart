import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../domain/models/handler.dart';
import '../../utils/json.dart';
import 'api_error.dart';
import 'auth_api.dart';
import 'base_api.dart';

/// Обгортка над `GET /api/handler/`.
///
/// Ендпоінт захищений — потрібен `access`-токен. Сервер віддає пагінований
/// список, беремо `results`.
class HandlerApi extends BaseApi {
  HandlerApi({super.dio, super.baseUrl});

  static const String _path = '/api/handler/';

  /// Список доступних скриптів-обробників.
  ///
  /// [search] — рядок пошуку: сервер фільтрує за назвою (`name`),
  /// регістронезалежно, по підрядку. Порожній — без фільтра.
  ///
  /// Кидає [AuthApiException] при будь-якій невдачі.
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

      return asMapList(response.data?['results']).map(Handler.fromJson).toList();
    } on DioException catch (e) {
      throw apiException(e, what: 'apiError.scriptsLoadFailed'.tr());
    }
  }

}
