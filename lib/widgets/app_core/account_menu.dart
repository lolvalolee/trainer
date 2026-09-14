import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../modules/core/auth_cubit.dart';
import '../../modules/encryption_keys_module/encryption_keys_routes_config.dart';

/// Випадаюче меню акаунта у правій частині верхньої панелі.
///
/// Саме меню не володіє ні профілем, ні навігацією: вихід робить через
/// [AuthCubit], а ключі шифрування — звичайним переходом. Тримаємо це тут,
/// щоб панель була однаковою на всіх екранах, а не збиралась щоразу заново.
class AccountMenu extends StatelessWidget {
  const AccountMenu({super.key});

  @override
  Widget build(BuildContext context) => PopupMenuButton<_AccountMenuAction>(
        tooltip: '',
        icon: const Icon(Icons.account_circle_outlined),
        onSelected: (action) => switch (action) {
          _AccountMenuAction.encryptionKeys =>
            Modular.to.pushNamed(EncryptionKeysListRoute().path()),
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

  Future<void> _signOut() async {
    await Modular.get<AuthCubit>().signOut();
    // Після виходу заставка знову покаже екран входу.
    Modular.to.navigate('/');
  }
}

/// Пункти випадаючого меню акаунта.
enum _AccountMenuAction { encryptionKeys, signOut }
