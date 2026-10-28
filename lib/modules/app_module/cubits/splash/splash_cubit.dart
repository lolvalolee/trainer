import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/content_type_repository.dart';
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
    required ContentTypeRepository contentTypes,
  })  : _settings = settings,
        _auth = auth,
        _keyVault = keyVault,
        _contentTypes = contentTypes,
        super(const SplashLoading());

  final SettingsRepository _settings;
  final AuthCubit _auth;
  final KeyVaultRepository _keyVault;
  final ContentTypeRepository _contentTypes;

  Future<void> initialise() async {
    // Усі операції стартують одночасно: пауза не додається до завантаження,
    // а лише задає нижню межу, щоб логотип не блимнув на 40 мс.
    await Future.wait([
      _settings.load(),
      _auth.load(),
      _keyVault.load(),
      Future<void>.delayed(splashMinimumDuration),
    ]);

    // Профіль грузимо одразу на старті (а не в конкретному екрані): від нього
    // залежить уся сесія — зона часу, мова, id для WebSocket-каналу. Лише для
    // залогіненого: без токена запит впаде.
    await _loadProfile();

    // Довідник типів контенту потрібен застосунку загалом, тож вантажимо тут,
    // а не ліниво в екрані. Лише для залогіненого: без токена запит впаде, а
    // після входу профіль усе одно перебудує сесію (див. `AuthCubit`).
    await _loadContentTypes();

    // Екран міг зникнути, поки ми чекали. emit() у закритий кубіт кидає.
    if (isClosed) return;
    emit(SplashReady(isLoggedIn: _auth.state.isLoggedIn));
  }

  /// Завантажує профіль користувача після відновлення токенів.
  ///
  /// Помилку ковтаємо: без профілю застосунок покаже екран входу, а повторний
  /// запит може зробити кубіт каналу (див. `UserSocketCubit`).
  Future<void> _loadProfile() async {
    if (!_auth.state.isLoggedIn) return;
    try {
      await _auth.loadProfile();
    } catch (_) {
      // Ігноруємо — профіль не критичний для старту заставки.
    }
  }

  /// Тягне довідник типів контенту, не валячи старт при невдачі.
  ///
  /// Помилку ковтаємо навмисно: без довідника застосунок працює (привʼязка
  /// коментарів просто не спрацює), а от падіння заставки заблокувало б усе.
  Future<void> _loadContentTypes() async {
    if (!_auth.state.isLoggedIn) return;
    try {
      await _contentTypes.load();
    } catch (_) {
      // Ігноруємо — довідник не критичний для входу в застосунок.
    }
  }
}

