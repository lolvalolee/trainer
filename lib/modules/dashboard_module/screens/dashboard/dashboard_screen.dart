import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../utils/navigate_mixin.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../custom_form_module/cubits/custom_forms/custom_forms_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../exercises_module/exercises_routes_config.dart';

/// Головний екран застосунку.
///
/// Показує профіль користувача і кнопки переходів. Список тренувань винесено
/// на окремий екран (вхід — з бокового меню). Профіль довантажується, якщо
/// його ще немає (застосунок відкрили зі збереженим токеном).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with NavigateMixin {
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final EncryptionKeysCubit _keys = Modular.get<EncryptionKeysCubit>();
  final CustomFormsCubit _customForms = Modular.get<CustomFormsCubit>();

  @override
  void initState() {
    super.initState();
    // Профіль уже міг бути завантажений після входу — тоді не дублюємо запит.
    if (_auth.state.user == null) _auth.loadProfile();
    // Ключі потрібні іконці в панелі на всіх екранах — вантажимо одразу.
    _keys.load();
    // Произвольные форми теж потрібні одразу після входу.
    _customForms.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'dashboard.title'.tr(),
        child: BlocBuilder<AuthCubit, AuthState>(
          bloc: _auth,
          builder: (context, state) {
            final user = state.user;

            if (user == null) {
              return Center(
                child: state.busy
                    ? const CircularProgressIndicator()
                    : Text(state.error ?? 'dashboard.profileError'.tr()),
              );
            }

            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 24),
              children: [
                _ProfileHeader(
                  name: user.displayName,
                  nickname: user.telegramNickname,
                ),
                const SizedBox(height: 32),
                AppButton(
                  label: 'dashboard.exercises'.tr(),
                  onPressed: () => navigatePush(ExercisesListRoute()),
                ),
              ],
            );
          },
        ),
      );
}

/// Імʼя та нік користувача.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, this.nickname});
  final String name;
  final String? nickname;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name.isEmpty ? 'common.user'.tr() : name,
          style: theme.textTheme.headlineLarge,
        ),
        if (nickname != null) ...[
          const SizedBox(height: 8),
          Text('@$nickname', style: theme.textTheme.labelSmall),
        ],
      ],
    );
  }
}
