import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/models/encryption_key.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../resources/constants.dart';

/// Мультивибір ключів шифрування у вигляді випадаючого списку.
///
/// Поле показує вибрані ключі чіпами **в порядку вибору**; тап розкриває
/// список ключів униз. Список не закривається після вибору — можна набрати
/// кілька поспіль; закривається тапом поза ним.
///
/// Сам вибір і розшифровку обробляє батько через [onToggle] — тут лише показ.
/// Спільний для форми вправи й форми произвольной форми.
class KeysMultiSelect extends StatefulWidget {
  const KeysMultiSelect({
    super.key,
    required this.cubit,
    required this.selected,
    required this.onToggle,
  });

  final EncryptionKeysCubit cubit;

  /// Вибрані id у порядку вибору.
  final List<int> selected;
  final ValueChanged<EncryptionKey> onToggle;

  @override
  State<KeysMultiSelect> createState() => _KeysMultiSelectState();
}

class _KeysMultiSelectState extends State<KeysMultiSelect> {
  final OverlayPortalController _overlay = OverlayPortalController();
  final LayerLink _link = LayerLink();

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
class _SelectedChips extends StatelessWidget {
  const _SelectedChips({
    required this.keys,
    required this.selected,
    required this.onToggle,
  });

  final List<EncryptionKey> keys;
  final List<int> selected;
  final ValueChanged<EncryptionKey> onToggle;

  @override
  Widget build(BuildContext context) {
    if (selected.isEmpty) {
      return const SizedBox(height: 24);
    }

    // Мапимо id у ключі, тримаючи порядок вибору з `selected`.
    final byId = {for (final key in keys) key.id: key};
    return Wrap(
      spacing: 6,
      runSpacing: -6,
      children: [
        for (final id in selected)
          if (byId[id] case final key?)
            Chip(
              label: Text(
                key.name.isEmpty ? 'common.noName'.tr() : key.name,
              ),
              onDeleted: () => onToggle(key),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
      ],
    );
  }
}

/// Розкритий список ключів під полем.
///
/// Вибране позначене галочкою; тап перемикає вибір, список лишається відкритим.
class _Dropdown extends StatelessWidget {
  const _Dropdown({
    required this.keys,
    required this.selected,
    required this.onToggle,
  });

  final List<EncryptionKey> keys;
  final List<int> selected;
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
