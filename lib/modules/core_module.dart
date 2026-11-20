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

/// Єдине джерело правди для репозиторіїв і сервісів.
///
/// Вони оголошені в [exportedBinds], а не в `binds`: власні binds модуля
/// приватні для його інжектора, і сусідній модуль, попросивши таку залежність,
/// отримав би `BindNotFoundException`. Кожен модуль, якому потрібен спільний
/// стан, імпортує цей — і всі отримують ті самі екземпляри.
class CoreModule extends Module {
  @override
  void exportedBinds(i) {
    i.addSingleton(AuthApi.new);
    i.addSingleton(() => AuthRepository(api: i<AuthApi>()));
    i.addSingleton(SettingsRepository.new);
    // Ключі-паролі користувача: живуть на рівні застосунку, бо потрібні й
    // формі ключа, і розшифруванню, і виходу (де їх стираємо).
    i.addSingleton(KeyVaultRepository.new);

    // Довідник типів контенту спільний для всього застосунку (привʼязка
    // коментарів до обʼєктів тощо), тож тримаємо його в ядрі, а не у фічі
    // notes, і вантажимо один раз на старті.
    i.addSingleton(ContentTypeApi.new);
    i.addSingleton(
      () => ContentTypeRepository(
        api: i<ContentTypeApi>(),
        auth: i<AuthRepository>(),
      ),
    );

    // «Показ на головній»: додати туди обʼєкт може будь-яка фіча (подія,
    // нагорода, …), тож джерело в ядрі, а не в кожному модулі окремо.
    i.addSingleton(MainPageDisplayApi.new);
    i.addSingleton(
      () => MainPageDisplayRepository(
        api: i<MainPageDisplayApi>(),
        auth: i<AuthRepository>(),
        contentTypes: i<ContentTypeRepository>(),
      ),
    );

    // Версія бекенду: порівнюється з версією клієнта на старті, щоб показати
    // попередження, коли фронт і сервер розійшлися. Версію фронтенду знає
    // `AppVersion` (дзеркало `version:` з pubspec).
    i.addSingleton(VersionApi.new);
    i.addSingleton(
      () => VersionRepository(
        api: i<VersionApi>(),
        appVersion: AppVersion.current,
      ),
    );

    // Ключі шифрування: список потрібен і формі ключа, і кожному
    // `EncryptedTextField`, і іконці замка в панелі. Тримаємо його в ядрі й
    // вантажимо один раз на старті (`App._initialise`), щоб не тягнути
    // список у кожній формі окремо.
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

    // Загальний для застосунку кубіт. Lazy, а не eager: eager-binds будуються
    // під час commit, ще до того як звʼязані інжектори підключені.
    i.addLazySingleton(() => SettingsCubit(repository: i<SettingsRepository>()));
    i.addLazySingleton(
      () => AuthCubit(
        repository: i<AuthRepository>(),
        contentTypes: i<ContentTypeRepository>(),
      ),
    );
    // Канал користувача: слідкує за сесією і тримає WebSocket `/ws/user/<id>/`.
    i.addLazySingleton(
      () => UserSocketCubit(
        auth: i<AuthCubit>(),
        authRepository: i<AuthRepository>(),
      ),
    );
  }
}

