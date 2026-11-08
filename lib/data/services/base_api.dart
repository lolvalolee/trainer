import 'package:dio/dio.dart';

/// Общая основа всех `*_api.dart`: `Dio` + базовая адреса из одного места.
///
/// Раньше в каждом из 18 api лежали одинаковые конструктор, поля
/// `_dio`/`_baseUrl` и константа адреса. Теперь api наследует [BaseApi] и
/// объявляет только своё:
///
/// ```dart
/// class UserStatusApi extends BaseApi {
///   UserStatusApi({super.dio, super.baseUrl});
///
///   static const String _path = '/api/user-status/';
///   ...
/// }
/// ```
///
/// Доступ к полям — [dio], [baseUrl], [url]. Поле `baseUrl` открыто
/// намеренно: часть api отдаёт его наружу (сборка полных URL медиа), а одна
/// константа адреса на всё приложение живёт здесь.
abstract class BaseApi {
  BaseApi({Dio? dio, String? baseUrl})
      : dio = dio ?? Dio(),
        baseUrl = baseUrl ?? defaultBaseUrl;

  /// Базовая адреса бекенду.
  ///
  /// Задаётся при сборке `--dart-define=API_BASE_URL=...`. Пустая строка
  /// (типично) — это **относительные** запросы к тому же хосту, с которого
  /// открыто приложение: так работает и за ngrok/прокси, и в проде, когда
  /// фронт и API на одном домене. Абсолютный адрес указывай только если API
  /// действительно отдельно.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  final Dio dio;

  /// Базовая адреса сервера. Публичная: часть api отдаёт её наружу, чтобы
  /// собрать полный URL медиа (сервер присылает `image` относительным путём).
  final String baseUrl;

  /// Полный URL: `baseUrl` + путь вида `/api/...`.
  String url(String path) => '$baseUrl$path';
}
