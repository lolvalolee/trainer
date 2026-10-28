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
import '../../modules/messages_module/cubits/messages/messages_cubit.dart';
import '../../modules/messages_module/messages_routes_config.dart';
import '../../modules/notes_module/notes_routes_config.dart';
import '../../modules/private_settings_module/private_settings_routes_config.dart';
import '../../modules/scripts_module/scripts_routes_config.dart';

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
          _MessagesIcon(),
          _KeysStatusIcon(),
          _AccountMenuButton(),
        ],
      );
}

/// Кнопка переходу до списку повідомлень із бейджем непрочитаних.
///
/// Кількість бере зі стану [MessagesCubit] (його вантажить dashboard на старті).
/// Самі повідомлення тягне екран — тут лише перехід і лічильник.
class _MessagesIcon extends StatelessWidget {
  const _MessagesIcon();

  @override
  Widget build(BuildContext context) {
    // Бин може бути ще не зареєстрований — напр. при холодному перезапуску
    // (F5), коли спільна шапка будується раніше за модуль повідомлень.
    // `tryGet` тоді поверне `null`: показуємо іконку без бейджа, не падаємо.
    final cubit = Modular.tryGet<MessagesCubit>();
    if (cubit == null) {
      return IconButton(
        tooltip: 'messages.title'.tr(),
        icon: const Icon(Icons.mail_outline),
        onPressed: () => Modular.to.pushNamed(MessagesListRoute().path()),
      );
    }

    return BlocBuilder<MessagesCubit, MessagesState>(
      bloc: cubit,
      builder: (context, state) {
        final count = state is MessagesReady ? state.count : 0;
        const icon = Icon(Icons.mail_outline);
        return IconButton(
          tooltip: 'messages.title'.tr(),
          // Бейдж лише коли є непрочитані.
          icon: count > 0
              ? Badge(label: Text('$count'), child: icon)
              : icon,
          onPressed: () => Modular.to.pushNamed(MessagesListRoute().path()),
        );
      },
    );
  }
}

/// Індикатор наявності ключів шифрування.
///
/// Іконка лише показує стан [EncryptionKeysCubit] і веде на список ключів;
/// сам список вантажиться на старті (див. dashboard), тож тут нічого не
/// запитуємо — менше зайвих запитів.
class _KeysStatusIcon extends StatelessWidget {
  const _KeysStatusIcon();

  @override
  Widget build(BuildContext context) {
    // Див. [_MessagesIcon]: шапка спільна для всіх екранів і може будуватись
    // до реєстрації бинів — тоді `tryGet` дає `null` і показуємо нейтральний
    // стан (відкритий замок), не падаючи.
    final cubit = Modular.tryGet<EncryptionKeysCubit>();
    if (cubit == null) {
      return IconButton(
        tooltip: 'encryptionKeys.title'.tr(),
        icon: const Icon(Icons.lock_open),
        onPressed: () =>
            Modular.to.pushNamed(EncryptionKeysListRoute().path()),
      );
    }

    return BlocBuilder<EncryptionKeysCubit, EncryptionKeysState>(
      bloc: cubit,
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
          _AccountMenuAction.notes =>
            Modular.to.pushNamed(NotesListRoute().path()),
          _AccountMenuAction.scripts =>
            Modular.to.pushNamed(ScriptsListRoute().path()),
          _AccountMenuAction.privateSettings =>
            Modular.to.pushNamed(PrivateSettingsRoute().path()),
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
            value: _AccountMenuAction.notes,
            child: Row(
              children: [
                const Icon(Icons.sticky_note_2_outlined, size: 20),
                const SizedBox(width: 12),
                Text('notes.title'.tr()),
              ],
            ),
          ),
          PopupMenuItem(
            value: _AccountMenuAction.scripts,
            child: Row(
              children: [
                const Icon(Icons.code, size: 20),
                const SizedBox(width: 12),
                Text('scripts.title'.tr()),
              ],
            ),
          ),
          PopupMenuItem(
            value: _AccountMenuAction.privateSettings,
            child: Row(
              children: [
                const Icon(Icons.lock_outline, size: 20),
                const SizedBox(width: 12),
                Text('privateSettings.title'.tr()),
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
enum _AccountMenuAction {
  encryptionKeys,
  customForms,
  notes,
  scripts,
  privateSettings,
  signOut,
}

