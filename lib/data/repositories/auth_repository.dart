import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/auth_session.dart';
import '../../domain/models/user.dart';
import '../services/auth_api.dart';
import '../services/auth_guard.dart';

/// Єдине місце, яке знає, як вхід робиться і де лежать токени.
///
/// Кубіти не звертаються ні до `SharedPreferences`, ні до [AuthApi] напряму —
/// вони говорять лише з репозиторієм. Тому логіку екрана можна тестувати,
/// підсунувши фейковий репозиторій.
class AuthRepository {
  AuthRepository({required AuthApi api}) : _api = api {
    // Сервер не принял токен ([AuthGuard.isExpired], сейчас — 401 от любого
    // api): токены больше не годятся, стираем их и снимаем сессию.
    //
    // Куда уводить пользователя, репозиторий **не** решает — он лишь
    // публикует новую сессию через [changes]. Навигацию делает `App`, а
    // экраном для этого случая служит `SessionExpiredScreen`.
    //
    // Флаг хранится до тех пор, пока сессию не восстановят, — на него
    // смотрит `App`, чтобы отличить отказ токена от обычного выхода.
    AuthGuard.expiredChanges.listen((_) {
      _sessionExpired = true;
      signOut();
    });
  }

  /// `true`, если сессия была снята из-за отказа сервера по токену, а не
  /// из-за ручного выхода. Сбрасывается при следующем успешном входе.
  bool get sessionExpired => _sessionExpired;
  bool _sessionExpired = false;

  static const _kAccess = 'auth.access';
  static const _kRefresh = 'auth.refresh';

  final AuthApi _api;

  SharedPreferences? _prefs;
  AuthSession _current = const AuthSession.loggedOut();

  final _controller = StreamController<AuthSession>.broadcast();



  /// Останній відомий стан сесії. Читати безпечно ще до [load].
  AuthSession get current => _current;

  Stream<AuthSession> get changes => _controller.stream;

  /// Базова адреса сервера — щоб назовні можна було зібрати повний URL медіа.
  String get baseUrl => _api.baseUrl;

  /// `access`-токен для запитів; кидає [StateError], якщо користувач не ввійшов.
  ///
  /// Одна копія на всі репозиторії: раніше цей геттер був у кожному з 17.
  /// Кубіти ловлять [StateError] поряд з `AuthApiException` — поведінка та сама.
  String get tokenOrThrow {
    final token = _current.access;
    if (token == null || token.isEmpty) {
      throw StateError('Немає токена доступу — спершу потрібен вхід');
    }
    return token;
  }

  /// Читає збережені токени з диска. Викликається під час старту.
  Future<void> load() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    _publish(
      AuthSession(
      access: prefs.getString(_kAccess),
      refresh: prefs.getString(_kRefresh),
      ),
    );
  }

  /// Входить і зберігає токени. Кидає [AuthApiException] при невдачі — стан
  /// не змінюється, тож користувач лишається на екрані входу.
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final session = await _api.signIn(email: email, password: password);

    // Вход состоялся — прошлый отказ по токену больше не актуален.
    _sessionExpired = false;

    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kAccess, session.access ?? '');
    await prefs.setString(_kRefresh, session.refresh ?? '');

    _publish(session);
  }

  /// Завантажує профіль поточного користувача за збереженим `access`.
  ///
  /// Кидає [StateError], якщо входу немає (немає токена), і [AuthApiException],
  /// якщо сервер відмовив, — кубіт розрізняє ці випадки.
  Future<User> loadProfile() async {
    return _api.fetchProfile(accessToken: tokenOrThrow);
  }

  /// Оновлює профіль поточного користувача за збереженим `access`.
  ///
  /// Кидає [StateError], якщо входу немає, і [AuthApiException], якщо сервер
  /// відмовив.
  Future<User> updateProfile({
    String? firstName,
    String? lastName,
    String? telegramNickname,
    String? timezone,
    String? language,
    List<int>? imageBytes,
    String? imageFilename,
  }) {
    return _api.updateProfile(
      accessToken: tokenOrThrow,
      firstName: firstName,
      lastName: lastName,
      telegramNickname: telegramNickname,
      timezone: timezone,
      language: language,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
    );
  }

  /// Виходить і затирає токени з диска.
  Future<void> signOut() async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.remove(_kAccess);
    await prefs.remove(_kRefresh);
    _publish(const AuthSession.loggedOut());
  }

  void _publish(AuthSession next) {
    _current = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  Future<void> dispose() => _controller.close();
}

