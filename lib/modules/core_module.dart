import 'package:flutter_modular/flutter_modular.dart';

import '../data/repositories/auth_repository.dart';
import '../data/repositories/content_type_repository.dart';
import '../data/repositories/encryption_key_repository.dart';
import '../data/repositories/key_vault_repository.dart';
import '../data/repositories/main_page_display_repository.dart';
import '../resources/app_version.dart';
import '../data/repositories/settings_repository.dart';
import '../data/repositories/version_repository.dart';
import '../data/services/auth_api.dart';
import '../data/services/content_type_api.dart';
import '../data/services/encryption_key_api.dart';
import '../data/services/main_page_display_api.dart';
import '../data/services/version_api.dart';
import 'core/auth_cubit.dart';
import 'core/settings_cubit.dart';
import 'core/user_socket_cubit.dart';
import 'encryption_keys_module/cubits/encryption_keys_cubit.dart';

/// The single source of truth for the repositories and services.
///
/// They are declared in [exportedBinds], not in `binds`: a module's own binds
/// are private to its injector, and a sibling module asking for such a
/// dependency would get `BindNotFoundException`. Every module that needs shared
/// state imports this one — and they all get the same instances.
class CoreModule extends Module {
  @override
  void exportedBinds(i) {
    i.addSingleton(AuthApi.new);
    i.addSingleton(() => AuthRepository(api: i<AuthApi>()));
    i.addSingleton(SettingsRepository.new);
    // The user's key passwords: they live at app level because the key form,
    // the decryption and the sign-out (which clears them) all need them.
    i.addSingleton(KeyVaultRepository.new);

    // The content type directory is shared by the whole app (linking comments
    // to objects and so on), so it lives in the core rather than in the notes
    // feature, and is loaded once at start-up.
    i.addSingleton(ContentTypeApi.new);
    i.addSingleton(
      () => ContentTypeRepository(
        api: i<ContentTypeApi>(),
        auth: i<AuthRepository>(),
      ),
    );

    // "Show on the main page": any feature (an event, a reward, …) can put an
    // object there, so the source lives in the core, not in every module.
    i.addSingleton(MainPageDisplayApi.new);
    i.addSingleton(
      () => MainPageDisplayRepository(
        api: i<MainPageDisplayApi>(),
        auth: i<AuthRepository>(),
        contentTypes: i<ContentTypeRepository>(),
      ),
    );

    // The backend version: compared with the client version at start-up to
    // warn when the frontend and the server have drifted apart. The frontend
    // version comes from `AppVersion` (a mirror of `version:` in pubspec).
    i.addSingleton(VersionApi.new);
    i.addSingleton(
      () => VersionRepository(
        api: i<VersionApi>(),
        appVersion: AppVersion.current,
      ),
    );

    // The encryption keys: the list is needed by the key form, by every
    // `EncryptedTextField` and by the lock icon in the app bar. It lives in the
    // core and is loaded once at start-up (`App._initialise`), so no form has
    // to pull it on its own.
    i.addLazySingleton(EncryptionKeyApi.new);
    i.addLazySingleton(
      () => EncryptionKeyRepository(
        api: i<EncryptionKeyApi>(),
        auth: i<AuthRepository>(),
      ),
    );
    i.addLazySingleton(
      () => EncryptionKeysCubit(repository: i<EncryptionKeyRepository>()),
    );

    // A cubit shared by the whole app. Lazy rather than eager: eager binds are
    // built during commit, before the linked injectors are connected.
    i.addLazySingleton(() => SettingsCubit(repository: i<SettingsRepository>()));
    i.addLazySingleton(
      () => AuthCubit(
        repository: i<AuthRepository>(),
        contentTypes: i<ContentTypeRepository>(),
      ),
    );
    // The user socket: it follows the session and keeps `/ws/user/<id>/` open.
    i.addLazySingleton(
      () => UserSocketCubit(
        auth: i<AuthCubit>(),
        authRepository: i<AuthRepository>(),
      ),
    );
  }
}

