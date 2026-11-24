import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Поле тривалості: три числові поля — дні, години, хвилини.
///
/// Назовні віддає [Duration], який збирає сам: дні × 1440 + години × 60 +
/// хвилини. Форма не рахує нічого — тільки перетворює [Duration] у те, що
/// чекає сервер (`inSeconds`).
///
/// Кожне поле обмежене своїм діапазоном: години `0…23`, хвилини `0…59`,
/// дні — без верхньої межі. Порожнє поле вважається нулем.
class DurationField extends StatefulWidget {
  const DurationField({
    super.key,
    required this.label,
    required this.onChanged,
    this.initial,
    this.enabled = true,
  });

  /// Підпис над трьома полями.
  final String label;

  /// Початкове значення (наприклад, при редагуванні). `null` — усе по нулях.
  final Duration? initial;

  /// Викликається на кожну зміну — із повним [Duration].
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

  /// Нуль показуємо порожнім полем, щоб не змушувати стирати `0`.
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

/// Одна числова комірка тривалості. [max] `null` — без верхньої межі.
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

  /// Максимум, який ще приймаємо; усе більше обрізаємо до нього.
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

/// Не дає вписати число більше за [max]: зайве обрізається до [max].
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
