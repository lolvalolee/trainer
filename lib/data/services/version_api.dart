import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import 'api_error.dart';
import 'base_api.dart';

/// Обгортка над `GET /api/version/`.
///
/// Віддає версію бекенду рядком: `{"version": "0.0.1"}`. Потрібна, щоб
/// порівняти її з версією фронтенду (`pubspec.yaml`) і попередити про
/// розбіжність — старі клієнти з новим API ламаються мовчки, і без
/// попередження це виглядає як випадковий баг.
class VersionApi extends BaseApi {
  /// Авторизация этому эндпоинту не нужна, поэтому `dio` идёт **без**
  /// перехватчика токенов ([BaseApi.withNoAuthGuard]): 401 здесь (прокси,
  /// старый бекенд, кривой маршрут) не должен ни стирать токены, ни уводить
  /// на экран «сессия истекла».
  VersionApi({super.dio, super.baseUrl}) : super.withNoAuthGuard();

  static const String _path = '/api/version/';

  /// Завантажує версію бекенду. Кидає [VersionApiException] при невдачі.
  ///
  /// 401 — тоже неудача, но **локальная** и без последствий: сигнал токенов
  /// на этом `dio` не висит, токены не стираются, экран не меняется. Наверх
  /// уходит обычное исключение, которое старт застосунку уже умеет глотать.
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

/// Помилка запиту версії бекенду з готовим текстом для показу.
class VersionApiException implements Exception {
  VersionApiException(this.message);

  final String message;

  @override
  String toString() => message;
}
