import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/training.dart';
import '../../../../resources/constants.dart';
import '../../../../utils/navigate_mixin.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../custom_form_module/cubits/custom_forms/custom_forms_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../exercises_module/exercises_routes_config.dart';
import '../../../training_module/cubits/training/training_cubit.dart';
import '../../../training_module/training_routes_config.dart';

/// Головний екран застосунку.
///
/// Показує профіль користувача і список тренувань. Профіль довантажується,
/// якщо його ще немає (застосунок відкрили зі збереженим токеном).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with NavigateMixin {
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final TrainingCubit _trainings = Modular.get<TrainingCubit>();
  final EncryptionKeysCubit _keys = Modular.get<EncryptionKeysCubit>();
  final CustomFormsCubit _customForms = Modular.get<CustomFormsCubit>();

  @override
  void initState() {
    super.initState();
    // Профіль уже міг бути завантажений після входу — тоді не дублюємо запит.
    if (_auth.state.user == null) _auth.loadProfile();
    _trainings.load();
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
                _ProfileHeader(name: user.displayName, nickname: user.telegramNickname),
                const SizedBox(height: 24),
                _SectionTitle('dashboard.trainings'.tr()),
                const SizedBox(height: 12),
                AppButton(
                  label: 'dashboard.addTraining'.tr(),
                  onPressed: () => navigatePush(TrainingCreateRoute()),
                ),
                const SizedBox(height: 12),
                const _TrainingsList(),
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

/// Заголовок секції.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.titleMedium,
      );
}

/// Список тренувань: тягне стан із [TrainingCubit] і малює картки.
class _TrainingsList extends StatelessWidget {
  const _TrainingsList();

  @override
  Widget build(BuildContext context) => BlocBuilder<TrainingCubit, TrainingState>(
        bloc: Modular.get<TrainingCubit>(),
        builder: (context, state) => switch (state) {
          TrainingLoading() => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
          TrainingFailed(:final message) => Text(message),
          TrainingReady(:final trainings) => trainings.isEmpty
              ? Text('dashboard.noTrainings'.tr())
              : Column(
                  children: [
                    for (final training in trainings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _TrainingCard(training),
                      ),
                  ],
                ),
        },
      );
}

/// Картка одного тренування. Клік веде на екран деталей.
class _TrainingCard extends StatelessWidget {
  const _TrainingCard(this.training);

  final Training training;

  /// Текст заголовка. Локалізація живе тут, а не в моделі: модель не має
  /// доступу до `context`, тому повертає лише «сирі» дані, а переклад робить UI.
  String get _title {
    if (training.hasEventTitle) return training.event!.title.text;
    return 'dashboard.todoTrainingName'.tr();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(cardRadius),
        onTap: () =>
            Modular.to.pushNamed(TrainingDetailRoute(training.id).path()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(_title, style: theme.textTheme.bodyMedium),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}



