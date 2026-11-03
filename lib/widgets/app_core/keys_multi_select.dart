import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../domain/models/encryption_key.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../resources/constants.dart';
import '../../data/repositories/key_vault_repository.dart';

/// Мультивибір ключів шифрування у вигляді випадаючого списку.
///
/// Поле показує вибрані ключі чіпами **в порядку вибору**; тап розкриває
/// список ключів униз. Список не закривається після вибору — можна набрати
/// кілька поспіль; закривається тапом поза ним.
///
/// Ключ, пароль якого не введено ([passwordFor] віддає `null`), показуємо
/// **червоним**: ним не зашифрувати, і поле, яке він охороняє, — недоступне.
///
/// Сам вибір і розшифровку обробляє батько через [onToggle] — тут лише показ.
/// Спільний для форми вправи й форми произвольной форми.
class KeysMultiSelect extends StatefulWidget {
  const KeysMultiSelect({
    super.key,
    required this.cubit,
    required this.selected,
    required this.onToggle,
    this.passwordFor,
  });

  final EncryptionKeysCubit cubit;

  /// Вибрані id у порядку вибору.
  final List<int> selected;
  final ValueChanged<EncryptionKey> onToggle;

  /// Пароль для ключа за назвою (`null` — не введено). Якщо не передано,
  /// беремо з [KeyVaultRepository] — саме там живуть паролі.
  final String? Function(String name)? passwordFor;

  @override
  State<KeysMultiSelect> createState() => _KeysMultiSelectState();
}

class _KeysMultiSelectState extends State<KeysMultiSelect> {
  final OverlayPortalController _overlay = OverlayPortalController();
  final LayerLink _link = LayerLink();

  late final KeyVaultRepository _vault = Modular.get<KeyVaultRepository>();

  /// Чи є пароль для ключа [key] — від цього залежить червона підсвітка.
  bool _isDecrypted(EncryptionKey key) {
    final password = (widget.passwordFor ?? _vault.passwordFor)(key.name);
    return password != null && password.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<EncryptionKeysCubit, EncryptionKeysState>(
        bloc: widget.cubit,
        builder: (context, state) {
          final List<EncryptionKey> keys =
              state is EncryptionKeysReady ? state.keys : const [];
          if (keys.isEmpty) return const SizedBox.shrink();

          return OverlayPortal(
            controller: _overlay,
            // Тап поза списком закриває його.
            overlayChildBuilder: (context) => Positioned(
              width: 280,
              child: CompositedTransformFollower(
                link: _link,
                offset: const Offset(0, 56),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: TapRegion(
                    onTapOutside: (_) => _overlay.hide(),
                    child: _Dropdown(
                      keys: keys,
                      selected: widget.selected,
                      isDecrypted: _isDecrypted,
                      onToggle: widget.onToggle,
                    ),
                  ),
                ),
              ),
            ),
            child: CompositedTransformTarget(
              link: _link,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'exercises.keys'.tr(),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _overlay.toggle,
                    borderRadius: BorderRadius.circular(cardRadius),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                        suffixIcon: Icon(Icons.arrow_drop_down),
                      ),
                      child: _SelectedChips(
                        keys: keys,
                        selected: widget.selected,
                        isDecrypted: _isDecrypted,
                        onToggle: widget.onToggle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

/// Чіпи вибраних ключів у порядку вибору. Порожній вибір — заглушка.
///
/// Нерасшифрований ключ (без пароля) — червоний: підписати ним неможливо.
class _SelectedChips extends StatelessWidget {
  const _SelectedChips({
    required this.keys,
    required this.selected,
    required this.isDecrypted,
    required this.onToggle,
  });

  final List<EncryptionKey> keys;
  final List<int> selected;
  final bool Function(EncryptionKey key) isDecrypted;
  final ValueChanged<EncryptionKey> onToggle;

  @override
  Widget build(BuildContext context) {
    if (selected.isEmpty) {
      return const SizedBox(height: 24);
    }

    final theme = Theme.of(context);
    // Мапимо id у ключі, тримаючи порядок вибору з `selected`.
    final byId = {for (final key in keys) key.id: key};
    return Wrap(
      spacing: 6,
      runSpacing: -6,
      children: [
        for (final id in selected)
          if (byId[id] case final key?)
            _colorize(
              Chip(
                label: Text(
                  key.name.isEmpty ? 'common.noName'.tr() : key.name,
                ),
                onDeleted: () => onToggle(key),
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              isDecrypted(key) ? null : theme.colorScheme.error,
            ),
      ],
    );
  }

  /// Перефарбовує весь чіп у [color] (або лишає як є, якщо `null`).
  ///
  /// `Chip` не має параметра кольору тексту, тож підпис і рамку задаємо
  /// через `labelStyle`/`shape`, а фон — через `backgroundColor`.
  Widget _colorize(Widget chip, Color? color) {
    if (color == null) return chip;
    final source = chip as Chip;
    return Chip(
      label: DefaultTextStyle.merge(
        style: TextStyle(color: color),
        child: source.label,
      ),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onDeleted: source.onDeleted,
      deleteIconColor: color,
      materialTapTargetSize: source.materialTapTargetSize,
    );
  }
}

/// Розкритий список ключів під полем.
///
/// Вибране позначене галочкою; тап перемикає вибір, список лишається відкритим.
/// Нерасшифрований ключ — червоним.
class _Dropdown extends StatelessWidget {
  const _Dropdown({
    required this.keys,
    required this.selected,
    required this.isDecrypted,
    required this.onToggle,
  });

  final List<EncryptionKey> keys;
  final List<int> selected;
  final bool Function(EncryptionKey key) isDecrypted;
  final ValueChanged<EncryptionKey> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(cardRadius),
      color: theme.colorScheme.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 240),
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            for (final key in keys)
              ListTile(
                dense: true,
                title: Text(
                  key.name.isEmpty ? 'common.noName'.tr() : key.name,
                  style: isDecrypted(key)
                      ? null
                      : TextStyle(color: theme.colorScheme.error),
                ),
                trailing: selected.contains(key.id)
                    ? Icon(Icons.check, color: theme.colorScheme.primary)
                    : null,
                onTap: () => onToggle(key),
              ),
          ],
        ),
      ),
    );
  }
}
