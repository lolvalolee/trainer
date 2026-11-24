import 'package:flutter/material.dart';

/// One action menu item — what a screen passes to [showActionsDialog].
///
/// An item is **data**: it does not know how it is drawn. A plain item is drawn
/// by the dialog itself, an unusual one through the optional [builder].
class DialogAction<T> {
  const DialogAction({
    required this.label,
    required this.icon,
    this.destructive = false,
    this.value,
    this.onTap,
    this.builder,
  });

  /// The item label.
  final String label;

  /// The leading icon.
  final IconData icon;

  /// A red item (deletion and other irreversible actions).
  final bool destructive;

  /// What the dialog returns. The screen compares it with its own `enum` — so a
  /// new item is added without touching the dialog.
  final T? value;

  /// Handle **inside** the dialog. For items that are the same on many screens
  /// ("copy id", for example): the function lives in one place.
  ///
  /// When set, [value] is not returned: the dialog closes by calling [onTap].
  final VoidCallback? onTap;

  /// Draw the item its own way. `null` means a plain `ListTile`.
  ///
  /// Needed for a look the fields cannot express (`SwitchListTile`, a caption
  /// under the label). The widget a screen supplies in one place is reused from
  /// the helper afterwards — not copied into every screen.
  final Widget Function(BuildContext context, DialogAction<T> action)? builder;
}

/// The universal action menu: a title plus a list of items.
///
/// Returns the chosen item's [DialogAction.value], or `null` when the dialog was
/// closed. `null` is **not** returned when the item had a
/// [DialogAction.onTap]: such an item closes the dialog itself and hands nothing
/// back.
///
/// The dialog holds no business logic: what to do with the choice is the
/// screen's decision.
Future<T?> showActionsDialog<T>(
  BuildContext context, {
  required List<DialogAction<T>> actions,
  String? title,
}) {
  return showDialog<T>(
    context: context,
    builder: (context) => AlertDialog(
      title: title == null
          ? null
          : Text(title, style: Theme.of(context).textTheme.titleMedium),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final action in actions) _buildAction(context, action),
        ],
      ),
    ),
  );
}

/// Draws one item: the screen's [DialogAction.builder] when set, otherwise a
/// plain `ListTile`.
///
/// The decision is made here, in one place: the screen only fills the item in.
Widget _buildAction<T>(BuildContext context, DialogAction<T> action) {
  final custom = action.builder;
  if (custom != null) return custom(context, action);

  final theme = Theme.of(context);
  final color = action.destructive ? theme.colorScheme.error : null;

  return ListTile(
    leading: Icon(action.icon, color: color),
    title: Text(action.label, style: TextStyle(color: color)),
    onTap: () => _onTap<T>(context, action),
  );
}

/// Closes the dialog: an item with a [DialogAction.onTap] runs it first.
void _onTap<T>(BuildContext context, DialogAction<T> action) {
  Navigator.of(context).pop(action.onTap == null ? action.value : null);
  action.onTap?.call();
}
