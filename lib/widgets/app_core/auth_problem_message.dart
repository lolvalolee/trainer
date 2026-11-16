import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../data/services/auth_api.dart';
import '../../modules/login_module/login_routes_config.dart';
import 'app_message.dart';

/// Сообщение об ошибке загрузки/действия.
///
/// Если проблема в **доступе** ([AuthApiException.isAuthProblem]: 401/403 или
/// отсутствующий токен) — под текстом появляется кнопка «Перейти до входу»:
/// только там вход действительно поможет. При прочих ошибках (400, 500, нет
/// сети) её нет — там остаётся «Повторити».
class AuthProblemMessage extends StatelessWidget {
  const AuthProblemMessage({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel,
    this.isAuthProblem = false,
    this.icon = Icons.error_outline,
    this.title = 'Помилка',
  });

  /// Текст ошибки: формулировка сервера или фраза api.
  final String message;

  /// Повтор попытки. `null` — кнопки «Повторити» нет.
  final VoidCallback? onRetry;
  final String? retryLabel;

  /// Ошибка связана с доступом — тогда показываем вход.
  final bool isAuthProblem;
  final IconData icon;
  final String title;

  /// Собирает виджет из исключения: определяет, есть ли проблема с доступом.
  factory AuthProblemMessage.fromException(
    Object error, {
    VoidCallback? onRetry,
    String? retryLabel,
  }) {
    final exception = error is AuthApiException ? error : null;
    return AuthProblemMessage(
      message: exception?.message ?? error.toString(),
      onRetry: onRetry,
      retryLabel: retryLabel,
      // `StateError` от `tokenOrThrow` — нет токена, то есть тоже про доступ.
      isAuthProblem: (exception?.isAuthProblem ?? false) || error is StateError,
    );
  }

  @override
  Widget build(BuildContext context) => AppMessage(
        icon: isAuthProblem ? Icons.lock_outline : icon,
        title: title,
        subtitle: message,
        actionLabel: onRetry == null ? null : (retryLabel ?? 'Повторити'),
        onAction: onRetry,
        action2Label: isAuthProblem ? 'Перейти до входу' : null,
        onAction2: isAuthProblem
            ? () => Modular.to.pushNamedAndRemoveUntil(
                  LoginRoute().path(),
                  (_) => false,
                )
            : null,
      );
}
