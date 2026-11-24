import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// A date-time input field: a tap opens the date picker, then the time picker.
///
/// The value is kept as an ISO string (empty — not chosen). The conversion to
/// JSON is done by whoever reads [value]: this widget only collects and
/// shows.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// The field label.
  final String label;

  /// The current value — an ISO string, or an empty string when not chosen.
  final String value;
  final ValueChanged<String> onChanged;

  /// Opens the date picker and then the time picker. Cancelling either step
  /// keeps the previous value.
  Future<void> _pick(BuildContext context) async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(value) ?? now;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!context.mounted) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? 0,
      time?.minute ?? 0,
    );
    onChanged(picked.toIso8601String());
  }

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: () => _pick(context),
        borderRadius: BorderRadius.circular(4),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            isDense: true,
            suffixIcon: const Icon(Icons.event, size: 18),
          ),
          child: Text(
            value.isEmpty ? 'training.pickDateTime'.tr() : value,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
}
