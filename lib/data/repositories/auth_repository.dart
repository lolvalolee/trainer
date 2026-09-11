import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/auth_session.dart';
import '../services/auth_api.dart';

/// Єдине місце, яке знає, як вхід робиться і де лежать токени.
///
/// Кубіти не звертаються ні до `SharedPreferences`, ні до [AuthApi] напряму —
/// вони говорять лише з репозиторієм. Тому логіку екрана можна тестувати,
/// підсунувши фейковий репозиторій.
class AuthRepository {
  AuthRepository({required AuthApi api}) : _api = api;

  static const _kAccess = 'auth.access';
  static const _kRefresh = 'auth.refresh';

  final AuthApi _api;

  SharedPreferences? _prefs;
  AuthSession _current = const AuthSession.loggedOut();

  final _controller = StreamController<AuthSession>.broadcast();

  /// Останній відомий стан сесії. Читати безпечно ще до [load].
  AuthSession get current => _current;

  Stream<AuthSession> get changes => _controller.stream;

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

    final prefs = _prefs ??= await SharedPreferences.getInstance();
    await prefs.setString(_kAccess, session.access ?? '');
    await prefs.setString(_kRefresh, session.refresh ?? '');

    _publish(session);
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

