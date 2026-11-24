import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/key_vault_repository.dart';
import '../../modules/core/auth_cubit.dart';
import '../../modules/encryption_keys_module/encryption_keys_routes_config.dart';
import '../../utils/decrypted_cache.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../modules/messages_module/cubits/messages/messages_cubit.dart';
import '../../modules/messages_module/messages_routes_config.dart';
import '../../modules/notes_module/notes_routes_config.dart';
import '../../modules/settings_module/settings_routes_config.dart';

/// The account dropdown in the right part of the top bar.
///
/// Left of the account icon sits the encryption keys indicator: locked when the
/// user has at least one key, unlocked when there are none.
///
/// The menu itself owns neither the profile nor navigation: signing out goes
/// through [AuthCubit], the other items are plain navigations. It lives here so
/// the bar looks the same on every screen instead of being rebuilt each time.
/// Navigation sections (including "tools") live in the side menu
/// (`AppDrawer`); the account menu has only the profile, notes and sign-out.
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

/// A button leading to the message list with an unread badge.
///
/// The count comes from the [MessagesCubit] state (the dashboard loads it at
/// start). The messages themselves are pulled by the screen — here only the
/// navigation and the counter.
class _MessagesIcon extends StatelessWidget {
  const _MessagesIcon();

  @override
  Widget build(BuildContext context) {
    // The bind may not be registered yet — e.g. on a cold reload (F5), when the
    // shared header builds before the messages module. `tryGet` then returns
    // `null`: the icon is shown without a badge instead of crashing.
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
          // The badge appears only when there are unread messages.
          icon: count > 0
              ? Badge(label: Text('$count'), child: icon)
              : icon,
          onPressed: () => Modular.to.pushNamed(MessagesListRoute().path()),
        );
      },
    );
  }
}

/// The encryption keys presence indicator.
///
/// The icon only reflects the [EncryptionKeysCubit] state and leads to the key
/// list; the list itself loads at start (see the dashboard), so nothing is
/// requested here — fewer needless requests.
class _KeysStatusIcon extends StatelessWidget {
  const _KeysStatusIcon();

  @override
  Widget build(BuildContext context) {
    // See [_MessagesIcon]: the header is shared by all screens and may build
    // before the binds are registered — `tryGet` then gives `null` and a neutral
    // state (an open lock) is shown instead of crashing.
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

/// The button that opens the account menu.
///
/// The items are flat: profile, notes, sign-out. "Tools" live in the side menu
/// (`AppDrawer`) so navigation is not duplicated.
class _AccountMenuButton extends StatelessWidget {
  const _AccountMenuButton();

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: [
          MenuItemButton(
            leadingIcon: const Icon(Icons.person_outline, size: 20),
            onPressed: () =>
                Modular.to.pushNamed(ProfileEditRoute().path()),
            child: Text('accountMenu.profile'.tr()),
          ),
          MenuItemButton(
            leadingIcon: const Icon(Icons.sticky_note_2_outlined, size: 20),
            onPressed: () => Modular.to.pushNamed(NotesListRoute().path()),
            child: Text('notes.title'.tr()),
          ),
          const Divider(height: 1),
          MenuItemButton(
            leadingIcon: const Icon(Icons.logout, size: 20),
            onPressed: _signOut,
            child: Text('dashboard.signOut'.tr()),
          ),
        ],
        builder: (context, controller, child) => IconButton(
          tooltip: '',
          icon: const Icon(Icons.account_circle_outlined),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
        ),
      );
}

Future<void> _signOut() async {
  // The stored key passwords are wiped first: they belong to this user and
  // must not stay on the device after signing out.
  await Modular.get<KeyVaultRepository>().clear();
  // The decryption cache is reset too — old values cannot be shown without the
  // passwords.
  DecryptedCache.instance.clear();
  await Modular.get<AuthCubit>().signOut();
  // After signing out the splash screen shows the login screen again.
  Modular.to.navigate('/');
}
