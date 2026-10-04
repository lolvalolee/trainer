import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/key_vault_repository.dart';
import '../../modules/core/auth_cubit.dart';
import '../../utils/decrypted_cache.dart';
import '../../modules/custom_form_module/custom_form_routes_config.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../modules/encryption_keys_module/encryption_keys_routes_config.dart';

/// Випадаюче меню акаунта у правій частині верхньої панелі.
///
/// Ліворуч від іконки акаунта стоїть індикатор ключів шифрування: замкнений,
/// якщо в користувача є хоч один ключ, і відкритий — якщо ключів немає.
///
/// Саме меню не володіє ні профілем, ні навігацією: вихід робить через
/// [AuthCubit], а ключі шифрування — звичайним переходом. Тримаємо це тут,
/// щоб панель була однаковою на всіх екранах, а не збиралась щоразу заново.
class AccountMenu extends StatelessWidget {
  const AccountMenu({super.key});

  @override
  Widget build(BuildContext context) => const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _KeysStatusIcon(),
          _AccountMenuButton(),
        ],
      );
}

/// Індикатор наявності ключів шифрування.
///
/// Іконка лише показує стан [EncryptionKeysCubit] і веде на список ключів;
/// сам список вантажиться на старті (див. dashboard), тож тут нічого не
/// запитуємо — менше зайвих запитів.
class _KeysStatusIcon extends StatelessWidget {
  const _KeysStatusIcon();

  @override
  Widget build(BuildContext context) => BlocBuilder<EncryptionKeysCubit,
      EncryptionKeysState>(
        bloc: Modular.get<EncryptionKeysCubit>(),
        builder: (context, state) {
          final hasKeys =
              state is EncryptionKeysReady && state.keys.isNotEmpty;
          return IconButton(
            tooltip: 'encryptionKeys.title'.tr(),
            icon: Icon(hasKeys ? Icons.lock : Icons.lock_open),
            onPressed: () =>
                Modular.to.pushNamed(EncryptionKeysListRoute().path()),
          );
        },
      );
}

/// Кнопка, що відкриває випадаюче меню.
class _AccountMenuButton extends StatelessWidget {
  const _AccountMenuButton();

  @override
  Widget build(BuildContext context) =>
      PopupMenuButton<_AccountMenuAction>(
        tooltip: '',
        icon: const Icon(Icons.account_circle_outlined),
        onSelected: (action) => switch (action) {
          _AccountMenuAction.encryptionKeys =>
            Modular.to.pushNamed(EncryptionKeysListRoute().path()),
          _AccountMenuAction.customForms =>
            Modular.to.pushNamed(CustomFormsListRoute().path()),
          _AccountMenuAction.signOut => _signOut(),
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            value: _AccountMenuAction.encryptionKeys,
            child: Row(
              children: [
                const Icon(Icons.vpn_key_outlined, size: 20),
                const SizedBox(width: 12),
                Text('encryptionKeys.title'.tr()),
              ],
            ),
          ),
          PopupMenuItem(
            value: _AccountMenuAction.customForms,
            child: Row(
              children: [
                const Icon(Icons.description_outlined, size: 20),
                const SizedBox(width: 12),
                Text('customForms.title'.tr()),
              ],
            ),
          ),
          PopupMenuItem(
            value: _AccountMenuAction.signOut,
            child: Row(
              children: [
                const Icon(Icons.logout, size: 20),
                const SizedBox(width: 12),
                Text('dashboard.signOut'.tr()),
              ],
            ),
          ),
        ],
      );
}

Future<void> _signOut() async {
  // Спершу затираємо збережені ключі-паролі: вони належать саме цьому
  // користувачу, і після виходу лишатися на пристрої не повинні.
  await Modular.get<KeyVaultRepository>().clear();
  // І скидаємо кеш розшифровок — без паролів старі значення показувати не можна.
  DecryptedCache.instance.clear();
  await Modular.get<AuthCubit>().signOut();
  // Після виходу заставка знову покаже екран входу.
  Modular.to.navigate('/');
}

/// Пункти випадаючого меню акаунта.
enum _AccountMenuAction { encryptionKeys, customForms, signOut }

