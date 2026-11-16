
import 'package:flutter/material.dart';

import '../../../../data/services/auth_guard.dart';
import '../../../../utils/navigate_mixin.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../login_routes_config.dart';

/// Экран «сессия истекла».
///
/// Отдельный экран, а не сообщение на месте: сервер не принял access-токен
/// ([AuthGuard.isExpired] — сейчас это только 401), и с любого экрана
/// приложения пользователя приводит **сюда**, а не на форму входа сразу.
/// Так человек понимает, что случилось, и одним нажатием возвращается во вход.
///
/// Решение «уводить сюда» принимается в одном месте — `App`
/// (`_leaveToLoginOnSignOut`), экраны про токен ничего не знают.
class SessionExpiredScreen extends StatelessWidget with NavigateMixin {
  const SessionExpiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppPage(
      title: 'Сессия истекла',
      // Аккаунт уже недействителен — меню с выходом тут неуместно.
      showAccountMenu: false,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.lock_clock_outlined,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Сервер не принял токен доступа',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'Войдите снова, чтобы продолжить работу.',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Перейти до входу',
              onPressed: () => navigateReplaceAll(LoginRoute()),
            ),
          ],
        ),
      ),
    );
  }
}
