import 'package:dio/dio.dart';

/// Одно место, где `DioException` превращается в текст для пользователя.
///
/// Раньше в каждом `*_api.dart` лежала своя копия `_messageFor` — 18 штук
/// с одинаковой логикой и только разным «хвостом». Теперь каждый api
/// передаёт сюда лишь фразу на случай, когда сервер ничего не объяснил:
///
/// ```dart
/// } on DioException catch (e) {
///   throw AuthApiException(apiErrorMessage(e, what: 'Не вдалося завантажити статуси'));
/// }
/// ```
///
/// Приоритет:
/// 1. `detail` от сервера — это его формулировка, её и показываем;
/// 2. таймаут / нет соединения — общие фразы (одинаковые во всём приложении);
/// 3. [what] — «что не удалось» в понимании конкретного api.
String apiErrorMessage(DioException e, {required String what}) {
  final data = e.response?.data;
  if (data is Map && data['detail'] is String) {
    return data['detail'] as String;
  }

  // Сервер вернул ошибку, но без `detail` (например, 400 с полями формы) —
  // это не наша фраза, и врать ею нельзя.
  if (e.response != null) {
    return 'Сервер повернув помилку (${e.response?.statusCode ?? '?'})';
  }

  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.sendTimeout:
      return 'Сервер не відповідає. Перевірте зʼєднання';
    case DioExceptionType.connectionError:
      return 'Не вдалося зʼєднатися із сервером';
    default:
      return what;
  }
}
