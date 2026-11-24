import 'package:flutter/material.dart';

import 'app_button.dart';

/// An empty list, an error, "nothing found" — one look for all three.
///
/// A state without data is a state too, and it deserves the same care as the
/// happy path. A screen that shows blank white on an error looks broken.
class AppMessage extends StatelessWidget {
  const AppMessage({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.action2Label,
    this.onAction2,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// The second action — **below the first one**.
  final String? action2Label;
  final VoidCallback? onAction2;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text(title, style: theme.textTheme.titleMedium),
          if (subtitle != null) ...[
            const SizedBox(height: 8),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall,
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 24),
            AppButton(label: actionLabel!, onPressed: onAction),
          ],
          if (action2Label != null && onAction2 != null) ...[
            const SizedBox(height: 8),
            AppButton(label: action2Label!, onPressed: onAction2),
          ],
        ],
      ),
    );
  }
}
