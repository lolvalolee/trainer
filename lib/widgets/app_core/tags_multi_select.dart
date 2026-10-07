import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../resources/constants.dart';

/// Мультивибір тегів: вибрані — чіпами, ввід із підказками й створенням нового.
///
/// Поле показує вибрані теги чіпами. Поки користувач пише назву, під полем
/// випадає список **наявних** тегів, що збігаються, а **найнижчим пунктом** —
/// «створити `<уведене>`». Тап по наявному додає його, тап по останньому —
/// додає новий тег (сервер створить його сам при збереженні).
///
/// Вибір і створення обробляє батько через [onAdd]; видалення — [onRemove].
/// Віджет не знає про модель тега — працює з [List<String>].
class TagsMultiSelect extends StatefulWidget {
  const TagsMultiSelect({
    super.key,
    required this.label,
    required this.selected,
    required this.suggestions,
    required this.onAdd,
    required this.onRemove,
  });

  /// Підпис поля.
  final String label;

  /// Вибрані назви тегів (у порядку додавання).
  final List<String> selected;

  /// Наявні теги для підказок (назви).
  final List<String> suggestions;

  /// Додати тег (обраний із підказок або щойно введений).
  final ValueChanged<String> onAdd;

  /// Прибрати тег.
  final ValueChanged<String> onRemove;

  @override
  State<TagsMultiSelect> createState() => _TagsMultiSelectState();
}

class _TagsMultiSelectState extends State<TagsMultiSelect> {
  final OverlayPortalController _overlay = OverlayPortalController();
  final LayerLink _link = LayerLink();
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    // Тап у поле показує підказки; ховає їх тап поза списком.
    _focus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!mounted) return;
    // Показуємо при фокусі. Ховаємо НЕ тут — інакше тап по підказці спершу
    // знімав би фокус з поля й згортав список раніше, ніж спрацює onTap.
    if (_focus.hasFocus) _overlay.show();
    setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChange);
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Назви, що збігаються з уведеним і ще не вибрані.
  List<String> get _matches {
    final query = _input.text.trim().toLowerCase();
    return [
      for (final name in widget.suggestions)
        if (!widget.selected.contains(name) &&
            (query.isEmpty || name.toLowerCase().contains(query)))
          name,
    ];
  }

  void _add(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty || widget.selected.contains(trimmed)) return;
    widget.onAdd(trimmed);
    _input.clear();
    // Лишаємо фокус, щоб можна було одразу додати ще.
    _focus.requestFocus();
    setState(() {});
  }

  void _remove(String name) {
    widget.onRemove(name);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _input.text.trim();
    final matches = _matches;
    final canCreate =
        query.isNotEmpty && !widget.selected.contains(query);

    return OverlayPortal(
      controller: _overlay,
      overlayChildBuilder: (context) {
        // Нічого не пропонуємо — слой не потрібен.
        if (matches.isEmpty && !canCreate) {
          return const SizedBox.shrink();
        }
        return Positioned(
          width: 280,
          child: CompositedTransformFollower(
            link: _link,
            offset: const Offset(0, 56),
            child: Align(
              alignment: Alignment.topLeft,
              child: TapRegion(
                // Тап поза списком закриває підказки (фокус не чіпаємо —
                // інакше тап по самій підказці згортав би список завчасно).
                onTapOutside: (_) => _overlay.hide(),
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(cardRadius),
                  color: theme.colorScheme.surface,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 240),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final name in matches)
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.tag, size: 18),
                            title: Text(name),
                            onTap: () => _add(name),
                          ),
                        // Найнижчий пункт — це те, що користувач зараз увів
                        // (створиться при збереженні). Показуємо як є.
                        if (canCreate)
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.add, size: 18),
                            title: Text(query),
                            onTap: () => _add(query),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
      child: CompositedTransformTarget(
        link: _link,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(widget.label, style: theme.textTheme.labelSmall),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _input,
              focusNode: _focus,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                isDense: true,
                suffixIcon: const Icon(Icons.sell_outlined),
                hintText: 'tags.hint'.tr(),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: _add,
            ),
            if (widget.selected.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 0,
                  children: [
                    for (final name in widget.selected)
                      Chip(
                        label: Text(name),
                        onDeleted: () => _remove(name),
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
