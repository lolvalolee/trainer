import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A duration field: three numeric fields — days, hours, minutes.
///
/// It hands out a [Duration] it assembles itself: days × 1440 + hours × 60 +
/// minutes. A form computes nothing — it only turns the [Duration] into what
/// the server expects (`inSeconds`).
///
/// Each field is bounded by its own range: hours `0…23`, minutes `0…59`, days
/// with no upper bound. An empty field counts as zero.
class DurationField extends StatefulWidget {
  const DurationField({
    super.key,
    required this.label,
    required this.onChanged,
    this.initial,
    this.enabled = true,
  });

  /// The label above the three fields.
  final String label;

  /// The initial value (on editing, for example). `null` — all zeros.
  final Duration? initial;

  /// Called on every change — with the full [Duration].
  final ValueChanged<Duration> onChanged;

  final bool enabled;

  @override
  State<DurationField> createState() => _DurationFieldState();
}

class _DurationFieldState extends State<DurationField> {
  late final TextEditingController _days;
  late final TextEditingController _hours;
  late final TextEditingController _minutes;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial ?? Duration.zero;
    _days = TextEditingController(text: _textOf(initial.inDays));
    _hours = TextEditingController(text: _textOf(initial.inHours % 24));
    _minutes = TextEditingController(text: _textOf(initial.inMinutes % 60));
  }

  /// Zero is shown as an empty field, so the user does not have to erase `0`.
  String _textOf(int value) => value == 0 ? '' : '$value';

  @override
  void dispose() {
    _days.dispose();
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  int _read(TextEditingController controller) =>
      int.tryParse(controller.text.trim()) ?? 0;

  Duration get _value => Duration(
        days: _read(_days),
        hours: _read(_hours),
        minutes: _read(_minutes),
      );

  void _changed() => widget.onChanged(_value);

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: InputDecoration(
          labelText: widget.label,
          border: const OutlineInputBorder(),
        ),
        child: Row(
          children: [
            Expanded(
              child: _NumberBox(
                key: const ValueKey('duration-days'),
                label: 'common.days'.tr(),
                controller: _days,
                max: null,
                enabled: widget.enabled,
                onChanged: _changed,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _NumberBox(
                key: const ValueKey('duration-hours'),
                label: 'common.hours'.tr(),
                controller: _hours,
                max: 23,
                enabled: widget.enabled,
                onChanged: _changed,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _NumberBox(
                key: const ValueKey('duration-minutes'),
                label: 'common.minutes'.tr(),
                controller: _minutes,
                max: 59,
                enabled: widget.enabled,
                onChanged: _changed,
              ),
            ),
          ],
        ),
      );
}

/// One numeric cell of a duration. [max] `null` — no upper bound.
class _NumberBox extends StatelessWidget {
  const _NumberBox({
    super.key,
    required this.label,
    required this.controller,
    required this.max,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;

  /// The maximum accepted; anything bigger is clipped to it.
  final int? max;

  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: controller,
            enabled: enabled,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              if (max != null) _MaxValueFormatter(max!),
            ],
            decoration: const InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: '0',
            ),
            onChanged: (_) => onChanged(),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 2, bottom: 4),
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      );
}

/// Prevents typing a number above [max]: the excess is clipped to [max].
class _MaxValueFormatter extends TextInputFormatter {
  _MaxValueFormatter(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final value = int.tryParse(newValue.text);
    if (value == null || value <= max) return newValue;

    final clamped = '$max';
    return TextEditingValue(
      text: clamped,
      selection: TextSelection.collapsed(offset: clamped.length),
    );
  }
}
