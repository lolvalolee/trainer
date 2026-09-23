import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// Поле вводу дати-часу: тап відкриває вибір дати, потім часу.
///
/// Значення тримаємо як ISO-рядок (порожній — не обрано). Самі перетворення
/// в JSON робить той, хто читає [value]: тут лише збір і показ.
class DateTimeField extends StatelessWidget {
  const DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  /// Підпис поля.
  final String label;

  /// Поточне значення — ISO-рядок або порожній рядок, якщо не обрано.
  final String value;
  final ValueChanged<String> onChanged;

  /// Відкриває послідовно вибір дати й часу. Скасування будь-якого кроку
  /// лишає попереднє значення.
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
