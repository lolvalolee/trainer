import 'package:flutter/material.dart';

/// The form's main button: "Save", "Add", "Create".
///
/// While [saving] the button is blocked and shows a spinner instead of the
/// label. If [onPressed] is `null` (the form is not ready to save) the button
/// is inactive too.
///
/// Rendering only: what "saving" means is up to the form.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.saving,
    required this.onPressed,
  });

  /// The button text (`'common.save'.tr()` and the like).
  final String label;

  /// Saving is in progress — a spinner and a block.
  final bool saving;

  /// What to do on tap; `null` — the button is inactive.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          // While saving, a second tap is impossible — this is also the
          // protection against sending twice.
          onPressed: saving ? null : onPressed,
          child: saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(label),
        ),
      );
}
