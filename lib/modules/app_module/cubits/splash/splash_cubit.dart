import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../resources/constants.dart';
import '../../../core/auth_cubit.dart';

part 'splash_state.dart';

/// Те, що має бути готовим до першого екрана.
///
/// Сюди йде лише ініціалізація рівня застосунку — налаштування, авторизація,
/// сховище ключів, віддалений конфіг. Дані конкретного екрана вантажить кубіт
/// того екрана, інакше заставка з часом перетворюється на звалище всіх
/// завантажень.
class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    required SettingsRepository settings,
    required AuthCubit auth,
    required KeyVaultRepository keyVault,
  })  : _settings = settings,
        _auth = auth,
        _keyVault = keyVault,
        super(const SplashLoading());

  final SettingsRepository _settings;
  final AuthCubit _auth;
  final KeyVaultRepository _keyVault;

  Future<void> initialise() async {
    // Усі операції стартують одночасно: пауза не додається до завантаження,
    // а лише задає нижню межу, щоб логотип не блимнув на 40 мс.
    await Future.wait([
      _settings.load(),
      _auth.load(),
      _keyVault.load(),
      Future<void>.delayed(splashMinimumDuration),
    ]);

    // Екран міг зникнути, поки ми чекали. emit() у закритий кубіт кидає.
    if (isClosed) return;
    emit(SplashReady(isLoggedIn: _auth.state.isLoggedIn));
  }
}

