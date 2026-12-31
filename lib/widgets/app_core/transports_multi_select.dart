import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../domain/models/notification_transport.dart';

/// A notification transport multi-select as a list of checkboxes.
///
/// Every option is a [CheckboxListTile] shown right in the form — no dropdown:
/// a list of transports is short (desktop / email / telegram), so it is cheaper
/// to see all of them at once. The chosen ids are ticked; a tap on the row or
/// the box toggles the choice.
///
/// Display only: the pick itself is handled by the parent through [onToggle] —
/// the widget works with ids, not with the model.
class TransportsMultiSelect extends StatelessWidget {
  const TransportsMultiSelect({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onToggle,
  });

  /// The field label.
  final String label;

  /// All transports from the directory.
  final List<NotificationTransport> options;

  /// The chosen ids.
  final List<int> selected;

  /// A tap on a transport — adds or removes it.
  final ValueChanged<NotificationTransport> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(label, style: theme.textTheme.labelSmall),
        ),
        const SizedBox(height: 4),
        if (options.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'privateSettings.notificationTransportEmpty'.tr(),
              style: theme.textTheme.labelSmall,
            ),
          )
        else
          for (final option in options)
            CheckboxListTile(
              dense: true,
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              title: Text(
                option.name.isEmpty ? 'common.noName'.tr() : option.name,
              ),
              value: selected.contains(option.id),
              onChanged: (_) => onToggle(option),
            ),
      ],
    );
  }
}
