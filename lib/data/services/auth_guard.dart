import 'dart:async';

/// Единственный сигнал «access-токен не принят» на всё приложение.
///
/// Ставится перехватчиком в [BaseApi] на ответ, который [isExpired] считает
/// потерей доступа (сейчас — только **401**), от любого api.
///
/// Слушает его только `AuthRepository`: стирает токены и запоминает, что
/// сессию снял **сервер** (`sessionExpired`). Дальше по цепочке состояние
/// получает `AuthCubit` через `AuthRepository.changes`, а навигацию — на
/// `SessionExpiredScreen` либо на форму входа — выполняет `App`.
/// Кубиты и экраны на этот поток **не подписаны**.
class AuthGuard {
  AuthGuard._();

  /// Код ответа, на который заводим на экран «сессия истекла».
  ///
  /// Только **401** (`UNAUTHORIZED`): сервер не принял токен. Добавить сюда
  /// ещё код — значить «с этого кода тоже уводить на экран ошибки токена»:
  ///
  /// ```dart
  /// static const Set<int> expiredCodes = {401, 403};
  /// ```
  ///
  /// Расширение — **только эта константа**. Перехватчик и все, кто слушает
  /// сигнал, ничего больше не знают про коды.
  static const Set<int> expiredCodes = {401};

  /// Решает, считать ли ответ сервера потерей доступа.
  static bool isExpired(int? statusCode) =>
      statusCode != null && expiredCodes.contains(statusCode);

  static final StreamController<String> _expired =
      StreamController<String>.broadcast();

  /// Адрес сервера, к которому шёл запрос, получивший 401.
  static Stream<String> get expiredChanges => _expired.stream;

  /// Сообщает, что сервер не принял токен.
  static void expired(String baseUrl) {
    if (!_expired.isClosed) _expired.add(baseUrl);
  }
}
