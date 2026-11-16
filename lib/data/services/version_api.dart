import 'package:dio/dio.dart';

import 'api_error.dart';
import 'base_api.dart';

/// Обгортка над `GET /api/version/`.
///
/// Віддає версію бекенду рядком: `{"version": "0.0.1"}`. Потрібна, щоб
/// порівняти її з версією фронтенду (`pubspec.yaml`) і попередити про
/// розбіжність — старі клієнти з новим API ламаються мовчки, і без
/// попередження це виглядає як випадковий баг.
class VersionApi extends BaseApi {
  VersionApi({super.dio, super.baseUrl});

  static const String _path = '/api/version/';

  /// Завантажує версію бекенду. Кидає [VersionApiException] при невдачі.
  Future<String> fetchVersion() async {
    try {
      final response = await dio.get<dynamic>(url(_path));

      final data = response.data;
      if (data is Map && data['version'] is String) {
        return data['version'] as String;
      }

      throw VersionApiException('Сервер не повернув версію');
    } on DioException catch (e) {
      throw VersionApiException(
        apiErrorMessage(e, what: 'Не вдалося дізнатися версію сервера'),
      );
    }
  }
}

/// Помилка запиту версії бекенду з готовим текстом для показу.
class VersionApiException implements Exception {
  VersionApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
