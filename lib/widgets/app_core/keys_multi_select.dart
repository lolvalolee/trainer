import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../domain/models/encryption_key.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../resources/constants.dart';
import '../../data/repositories/key_vault_repository.dart';

/// The encryption keys multi-select as a dropdown.
///
/// The field shows the chosen keys as chips **in selection order**; a tap opens
/// the key list downwards. The list does not close after a pick — several can be
/// chosen in a row; it closes on a tap outside.
///
/// A key whose password is not entered ([passwordFor] returns `null`) is shown
/// **in red**: it cannot encrypt, and the field it guards is disabled.
///
/// The pick itself and the decryption are handled by the parent through
/// [onToggle] — this is display only. Shared by the exercise form and the
/// custom form.
class KeysMultiSelect extends StatefulWidget {
  const KeysMultiSelect({
    super.key,
    required this.cubit,
    required this.selected,
    required this.onToggle,
    this.passwordFor,
  });

  final EncryptionKeysCubit cubit;

  /// The chosen ids in selection order.
  final List<int> selected;
  final ValueChanged<EncryptionKey> onToggle;

  /// The password for the key named as given (`null` — not entered). When not
  /// passed it comes from [KeyVaultRepository] — that is where the passwords
  /// live.
  final String? Function(String name)? passwordFor;

  @override
  State<KeysMultiSelect> createState() => _KeysMultiSelectState();
}

class _KeysMultiSelectState extends State<KeysMultiSelect> {
  final OverlayPortalController _overlay = OverlayPortalController();
  final LayerLink _link = LayerLink();

  late final KeyVaultRepository _vault = Modular.get<KeyVaultRepository>();

  /// Whether there is a password for the key [key] — the red highlight depends
  /// on it.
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
            // A tap outside closes the list.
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

/// The chips of the chosen keys in selection order. An empty pick is a
/// placeholder.
///
/// A key that cannot be decrypted (no password) is red: it cannot sign.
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
    // Ids are mapped to keys while keeping the selection order from
    // `selected`.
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

  /// Repaints the whole chip in [color] (or leaves it as is for `null`).
  ///
  /// `Chip` has no text colour parameter, so the label is coloured through a
  /// merged text style, the border through `side`/`shape`, and the background
  /// through `backgroundColor`.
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

/// The opened key list under the field.
///
/// The chosen ones are ticked; a tap toggles the choice and the list stays open.
/// A key that cannot be decrypted is red.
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
