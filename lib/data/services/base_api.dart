import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;

import 'auth_guard.dart';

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
      : dio = _withAuthGuard(dio ?? Dio(), baseUrl ?? resolvedBaseUrl),
        baseUrl = baseUrl ?? resolvedBaseUrl;

  /// То же, но **без** перехватчика токенов.
  ///
  /// Нужно api, чей эндпоинт не требует авторизации: 401 от него — не признак
  /// просроченного access-токена (см. `VersionApi`). Иначе «я не знаю версию
  /// сервера» выкидывало бы пользователя с экрана «сессия истекла».
  BaseApi.withNoAuthGuard({Dio? dio, String? baseUrl})
      : dio = dio ?? Dio(),
        baseUrl = baseUrl ?? resolvedBaseUrl;

  /// Вешает перехватчик на [dio]: ответ, который [AuthGuard.isExpired]
  /// считает потерей доступа (сейчас — только **401**), значит, что
  /// access-токен не принят. Такой ответ касается всех api сразу, поэтому
  /// сигнал о нём живёт здесь, а не в каждом репозитории и кубите.
  ///
  /// Проверка стоит в **обоих** обработчиках, и это не дублирование:
  /// - `onError` — обычный путь. `validateStatus` по умолчанию пропускает
  ///   только 2xx, поэтому 401 Dio превращает в `DioException.badResponse`
  ///   и пускает по цепочке ошибок, а `onResponse` вызывается лишь для 2xx;
  /// - `onResponse` — страховка на случай, если конкретный [dio] настроен с
  ///   `validateStatus`, принимающим 4xx: тогда ответ придёт не ошибкой.
  ///
  /// Без ветки `onError` отказ по токену **не ловился вообще** — экран
  /// «сессия истекла» не открывался никогда.
  static Dio _withAuthGuard(Dio dio, String baseUrl) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onResponse: (response, handler) {
          if (AuthGuard.isExpired(response.statusCode)) {
            AuthGuard.expired(baseUrl);
          }
          handler.next(response);
        },
        onError: (error, handler) {
          if (AuthGuard.isExpired(error.response?.statusCode)) {
            AuthGuard.expired(baseUrl);
          }
          handler.next(error);
        },
      ),
    );
    return dio;
  }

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

  /// Адрес, который реально используется: явный [defaultBaseUrl], иначе —
  /// локальный бекенд для веба в отладке, иначе относительные запросы.
  ///
  /// Веб в debug по умолчанию стучится на `http://127.0.0.1:8000`, чтобы
  /// `flutter run -d chrome` работал на любом порту. Другой порт — без правки
  /// кода: `--dart-define=API_BASE_URL=http://127.0.0.1:8080`.
  static String get resolvedBaseUrl {
    if (defaultBaseUrl.isNotEmpty) return defaultBaseUrl;
    if (kIsWeb && kDebugMode) return 'http://127.0.0.1:8000';
    return '';
  }

  final Dio dio;

  /// Базовая адреса сервера. Публичная: часть api отдаёт её наружу, чтобы
  /// собрать полный URL медиа (сервер присылает `image` относительным путём).
  final String baseUrl;

  /// Полный URL: `baseUrl` + путь вида `/api/...`.
  String url(String path) => '$baseUrl$path';
}
