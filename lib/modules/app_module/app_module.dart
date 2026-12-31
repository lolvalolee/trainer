import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/content_type_repository.dart';
import '../../data/repositories/key_vault_repository.dart';
import '../../data/repositories/settings_repository.dart';
import '../core/auth_cubit.dart';
import '../core_module.dart';
import '../builds_module/builds_module.dart';
import '../builds_module/builds_routes_config.dart';
import '../calendar_module/calendar_module.dart';
import '../calendar_module/calendar_routes_config.dart';
import '../custom_form_module/custom_form_module.dart';
import '../custom_form_module/custom_form_routes_config.dart';
import '../dashboard_module/dashboard_module.dart';
import '../dashboard_module/dashboard_routes_config.dart';
import '../encryption_keys_module/encryption_keys_module.dart';
import '../api_keys_module/api_keys_module.dart';
import '../api_keys_module/api_keys_routes_config.dart';
import '../conditions_module/conditions_module.dart';
import '../conditions_module/conditions_routes_config.dart';
import '../encryption_keys_module/encryption_keys_routes_config.dart';
import '../exercises_module/exercises_module.dart';
import '../exercises_module/exercises_routes_config.dart';
import '../habits_module/habits_module.dart';
import '../habits_module/habits_routes_config.dart';
import '../login_module/login_module.dart';
import '../messages_module/messages_module.dart';
import '../messages_module/messages_routes_config.dart';
import '../notes_module/notes_module.dart';
import '../notes_module/notes_routes_config.dart';
import '../point_type_module/point_type_module.dart';
import '../point_type_module/point_type_routes_config.dart';
import '../private_settings_module/private_settings_module.dart';
import '../private_settings_module/private_settings_routes_config.dart';
import '../regular_events_module/regular_events_module.dart';
import '../regular_events_module/regular_events_routes_config.dart';
import '../reward_module/reward_module.dart';
import '../reward_module/reward_routes_config.dart';
import '../login_module/login_routes_config.dart';
import '../scripts_module/scripts_module.dart';
import '../scripts_module/scripts_routes_config.dart';
import '../settings_module/settings_module.dart';
import '../settings_module/settings_routes_config.dart';
import '../training_module/training_module.dart';
import '../training_module/training_routes_config.dart';
import '../user_status_module/user_status_module.dart';
import '../user_status_module/user_status_routes_config.dart';
import 'cubits/splash/splash_cubit.dart';
import 'screens/splash/splash_screen.dart';

/// The root. It owns nothing shared — that is [CoreModule]'s job — and only
/// says which module answers for which path prefix.
class AppModule extends Module {
  @override
  List<Module> get imports => [CoreModule()];

  @override
  void binds(i) {
    i.addLazySingleton(
      () => SplashCubit(
        settings: i<SettingsRepository>(),
        auth: i<AuthCubit>(),
        keyVault: i<KeyVaultRepository>(),
        contentTypes: i<ContentTypeRepository>(),
      ),
    );
  }

  @override
  void routes(r) {
    r.child('/', child: (_) => const SplashScreen());
    r.module(
      LoginRoutesConfig.moduleRoute,
      module: LoginModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      DashboardRoutesConfig.moduleRoute,
      module: DashboardModule(),
      transition: TransitionType.fadeIn,
    );
    r.module(
      ExercisesRoutesConfig.moduleRoute,
      module: ExercisesModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      TrainingRoutesConfig.moduleRoute,
      module: TrainingModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      SettingsRoutesConfig.moduleRoute,
      module: SettingsModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      EncryptionKeysRoutesConfig.moduleRoute,
      module: EncryptionKeysModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      ConditionsRoutesConfig.moduleRoute,
      module: ConditionsModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      ApiKeysRoutesConfig.moduleRoute,
      module: ApiKeysModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      CustomFormRoutesConfig.moduleRoute,
      module: CustomFormModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      NotesRoutesConfig.moduleRoute,
      module: NotesModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      PrivateSettingsRoutesConfig.moduleRoute,
      module: PrivateSettingsModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      MessagesRoutesConfig.moduleRoute,
      module: MessagesModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      HabitsRoutesConfig.moduleRoute,
      module: HabitsModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      RegularEventsRoutesConfig.moduleRoute,
      module: RegularEventsModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      CalendarRoutesConfig.moduleRoute,
      module: CalendarModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      ScriptsRoutesConfig.moduleRoute,
      module: ScriptsModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      UserStatusRoutesConfig.moduleRoute,
      module: UserStatusModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      PointTypeRoutesConfig.moduleRoute,
      module: PointTypeModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      RewardRoutesConfig.moduleRoute,
      module: RewardModule(),
      transition: TransitionType.rightToLeft,
    );
    r.module(
      BuildsRoutesConfig.moduleRoute,
      module: BuildsModule(),
      transition: TransitionType.rightToLeft,
    );
  }
}


