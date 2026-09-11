import 'package:equatable/equatable.dart';

/// Авторизаційна сесія користувача.
///
/// Незмінна, як і інші моделі. Містить `access`-токен (для запитів) і
/// `refresh`-токен (щоб згодом поновлювати access без повторного входу).
/// Токени зберігаються на пристрої, тому вхід переживає перезапуск.
class AuthSession extends Equatable {
  const AuthSession({this.access, this.refresh});

  const AuthSession.loggedOut() : access = null, refresh = null;

  final String? access;
  final String? refresh;

  /// Логічний предикат, яким користуються екрани, щоб не залежати від того,
  /// як саме зберігаються токени.
  bool get isLoggedIn => access != null && access!.isNotEmpty;

  AuthSession copyWith({String? access, String? refresh}) => AuthSession(
        access: access ?? this.access,
        refresh: refresh ?? this.refresh,
      );

  @override
  List<Object?> get props => [access, refresh];
}
