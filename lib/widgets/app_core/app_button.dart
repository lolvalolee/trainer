import 'package:flutter/material.dart';

import '../../resources/theme/app_text_styles.dart';

/// Основна кнопка застосунку.
///
/// [busy] показує спінер і сама блокує натискання: інакше кожен екран
/// заново винаходив би «не дай натиснути двічі, поки йде запит».
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 52,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              )
            : Text(label, style: AppTextStyles.button),
      ),
    );
  }
}
