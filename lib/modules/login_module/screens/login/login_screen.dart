import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../utils/navigate_mixin.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../dashboard_module/dashboard_routes_config.dart';

/// The login screen.
///
/// The look is deliberately plain: the flow matters, not the beauty — enter the
/// email and the password, get a token through [AuthCubit], go to the
/// dashboard.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with NavigateMixin {
  final AuthCubit _cubit = Modular.get<AuthCubit>();

  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = await _cubit.signIn(
      email: _email.text.trim(),
      password: _password.text,
    );

    // After the await the context may be gone — checked before navigating.
    if (!mounted) return;
    if (ok) navigateReplaceAll(DashboardRoute());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppPage(
      title: 'login.title'.tr(),
      // Nobody is signed in on this screen — the sign-out menu is out of place.
      showAccountMenu: false,
      child: BlocBuilder<AuthCubit, AuthState>(
        bloc: _cubit,
        builder: (context, state) => ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: InputDecoration(labelText: 'login.email'.tr()),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _password,
              obscureText: true,
              autofillHints: const [AutofillHints.password],
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(labelText: 'login.password'.tr()),
            ),
            if (state.error != null) ...[
              const SizedBox(height: 16),
              Text(
                state.error!,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: 24),
            AppButton(
              label: 'login.submit'.tr(),
              busy: state.busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

