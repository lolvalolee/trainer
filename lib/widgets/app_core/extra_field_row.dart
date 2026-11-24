import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../domain/models/extra_field.dart';

/// The input row of one `extra_data` field.
///
/// Three elements in one row: the name, the type and the value. The value
/// field is rendered by the chosen [ExtraFieldType] (text / number /
/// date-time). Reused everywhere the user composes `extra_data`.
class ExtraFieldRow extends StatefulWidget {
  const ExtraFieldRow({
    super.key,
    required this.field,
    required this.onChanged,
    required this.onRemove,
  });

  final ExtraField field;
  final ValueChanged<ExtraField> onChanged;
  final VoidCallback onRemove;

  @override
  State<ExtraFieldRow> createState() => _ExtraFieldRowState();
}

class _ExtraFieldRowState extends State<ExtraFieldRow> {
  /// The value controller; for `datetime` it is not used as manual input.
  late final TextEditingController _value =
      TextEditingController(text: widget.field.rawValue);

  @override
  void didUpdateWidget(covariant ExtraFieldRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The value may have been reset outside (a type change, say) — sync it.
    if (widget.field.rawValue != _value.text) {
      _value.text = widget.field.rawValue;
    }
  }

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final initial = DateTime.tryParse(widget.field.rawValue) ?? now;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? 0,
      time?.minute ?? 0,
    );
    widget.onChanged(
      widget.field.copyWith(rawValue: picked.toIso8601String()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              initialValue: widget.field.name,
              decoration: InputDecoration(
                labelText: 'extraData.name'.tr(),
                isDense: true,
              ),
              onChanged: (v) =>
                  widget.onChanged(widget.field.copyWith(name: v)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<ExtraFieldType>(
              initialValue: widget.field.type,
              isDense: true,
              decoration: InputDecoration(
                labelText: 'extraData.type'.tr(),
                isDense: true,
              ),
              items: [
                for (final type in ExtraFieldType.values)
                  DropdownMenuItem(value: type, child: Text(type.wire)),
              ],
              onChanged: (type) {
                if (type == null) return;
                // A type change resets the value — the old data makes no sense.
                widget.onChanged(
                  widget.field.copyWith(type: type, rawValue: ''),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Expanded(flex: 3, child: _valueInput(context)),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            color: Theme.of(context).colorScheme.error,
            onPressed: widget.onRemove,
          ),
        ],
      ),
    );
  }

  /// The value field, whose look depends on the chosen type.
  Widget _valueInput(BuildContext context) {
    switch (widget.field.type) {
      case ExtraFieldType.string:
        return TextFormField(
          controller: _value,
          decoration: InputDecoration(
            labelText: 'extraData.value'.tr(),
            isDense: true,
          ),
          onChanged: (v) =>
              widget.onChanged(widget.field.copyWith(rawValue: v)),
        );
      case ExtraFieldType.integer:
        return TextFormField(
          controller: _value,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'extraData.value'.tr(),
            isDense: true,
          ),
          onChanged: (v) =>
              widget.onChanged(widget.field.copyWith(rawValue: v)),
        );
      case ExtraFieldType.datetime:
        // Read-only — the value is picked in the date/time dialog.
        return InkWell(
          onTap: _pickDateTime,
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: 'extraData.value'.tr(),
              isDense: true,
              suffixIcon: const Icon(Icons.calendar_today, size: 16),
            ),
            child: Text(
              widget.field.rawValue.isEmpty
                  ? 'extraData.pick'.tr()
                  : widget.field.rawValue,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
    }
  }
}
