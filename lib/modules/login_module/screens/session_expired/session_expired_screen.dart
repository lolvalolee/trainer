import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../data/services/auth_guard.dart';
import '../../../../utils/navigate_mixin.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../login_routes_config.dart';

/// The "session expired" screen.
///
/// A separate screen rather than an inline message: the server rejected the
/// access token ([AuthGuard.isExpired] — 401 only, for now), and from any screen
/// of the app the user is brought **here**, not to the login form at once. That
/// way the person understands what happened and returns to login in one tap.
///
/// The decision "bring the user here" is made in one place — `App`
/// (`_leaveToLoginOnSignOut`); the screens know nothing about the token.
class SessionExpiredScreen extends StatelessWidget with NavigateMixin {
  const SessionExpiredScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppPage(
      title: 'login.sessionExpired'.tr(),
      // The account is no longer valid — the sign-out menu is out of place.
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
              'login.expiredReason'.tr(),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 8),
            Text(
              'login.expiredHint'.tr(),
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 24),
            AppButton(
              label: 'login.goToLogin'.tr(),
              onPressed: () => navigateReplaceAll(LoginRoute()),
            ),
          ],
        ),
      ),
    );
  }
}
