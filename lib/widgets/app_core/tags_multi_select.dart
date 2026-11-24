import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../resources/constants.dart';

/// A tag multi-select: the chosen ones as chips, input with suggestions and
/// creation of a new one.
///
/// The field shows the chosen tags as chips. While the user types a name, a
/// list of **existing** matching tags drops down under the field, and the
/// **bottom item** offers "create `<what was typed>`". A tap on an existing one
/// adds it, a tap on the last one adds a new tag (the server creates it on
/// save).
///
/// Picking and creating are handled by the parent through [onAdd]; removal
/// through [onRemove]. The widget knows nothing about the tag model — it works
/// with `List<String>`.
class TagsMultiSelect extends StatefulWidget {
  const TagsMultiSelect({
    super.key,
    required this.label,
    required this.selected,
    required this.suggestions,
    required this.onAdd,
    required this.onRemove,
  });

  /// The field label.
  final String label;

  /// The chosen tag names (in the order they were added).
  final List<String> selected;

  /// The existing tags used for suggestions (names).
  final List<String> suggestions;

  /// Add a tag (picked from the suggestions or just typed).
  final ValueChanged<String> onAdd;

  /// Remove a tag.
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
    // A tap into the field shows the suggestions; a tap outside hides them.
    _focus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!mounted) return;
    // Shown on focus. Hidden NOT here — otherwise a tap on a suggestion would
    // first drop the field's focus and collapse the list before onTap runs.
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

  /// Names matching what was typed and not chosen yet.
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
    // The focus is kept so another one can be added right away.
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
        // Nothing to offer — no overlay is needed.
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
                // A tap outside closes the suggestions (the focus is left alone
                // — otherwise a tap on a suggestion itself would collapse the
                // list too early).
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
                        // The bottom item is what the user is typing right now
                        // (created on save). Shown as is.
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
