import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/habit_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/handler.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/habit_detail/habit_detail_cubit.dart';

/// Форма створення умови (condition) для привычки.
///
/// Два випадаючих списки — подія (`case`) і дія (`action`). Варіанти беремо з
/// констант ([ConditionCase], [ConditionAction]); для привычки це
/// [ConditionCase.habit]. Дія за замовчуванням — порожня (правило без дії).
/// Залежно від вибору показуємо додаткові поля:
/// - `CASE_NOT_REPORTED_TILL` → поле часу (`extra_data.not_reported_till`);
/// - `ACTION_SEND_NOTIFY` → поле тексту (`extra_data.message`);
/// - `ACTION_RUN_SCRIPT` → вибір скрипта з `/api/handler/` (`extra_data.script`).
/// Секцію й `content_type` кубіт підставляє сам.
class ConditionFormScreen extends StatefulWidget {
  const ConditionFormScreen({super.key, required this.habitId});

  /// Id привычки — піде як `object_id` умови.
  final int habitId;

  @override
  State<ConditionFormScreen> createState() => _ConditionFormScreenState();
}

class _ConditionFormScreenState extends State<ConditionFormScreen> {
  final HabitDetailCubit _cubit = Modular.get<HabitDetailCubit>();
  final HabitRepository _repository = Modular.get<HabitRepository>();

  /// Варіанти подій (кандидат за замовчуванням — перший).
  final List<ConditionOption> _cases = ConditionCase.habit;

  /// Порожня дія — правило без дії. Стоїть першою і обрана за замовчуванням.
  static const ConditionOption _emptyAction = ConditionOption('', '');

  ConditionOption? _case;
  ConditionOption? _action;

  /// Час для `CASE_NOT_REPORTED_TILL` — показується лише для цієї події.
  TimeOfDay? _notReportedTill;

  /// Текст сповіщення для `ACTION_SEND_NOTIFY`.
  final TextEditingController _message = TextEditingController();

  /// Обраний скрипт для `ACTION_RUN_SCRIPT` (його `id` іде в extra_data).
  Handler? _script;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _case = _cases.isNotEmpty ? _cases.first : null;
    _action = _emptyAction;
  }

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  /// Чи обрано подію «не звітовано до» — від цього залежить поле часу.
  bool get _needsNotReportedTill =>
      _case?.value == ConditionCase.notReportedTill;

  /// Дії для випадаючого списку залежно від обраної події.
  ///
  /// Базово — порожня + усі загальні дії. Для події «не звітовано до»
  /// додаємо ще дію `ACTION_ASK_ACCOMPLISH`.
  List<ConditionOption> get _availableActions => [
        _emptyAction,
        ...ConditionAction.all,
        if (_needsNotReportedTill) ...ConditionAction.notReportedTill,
      ];

  /// Чи обрано дію «надіслати сповіщення» — від цього залежить поле тексту.
  bool get _needsMessage => _action?.value == ConditionAction.sendNotify;

  /// Чи обрано дію «запустити скрипт» — від цього залежить вибір скрипта.
  bool get _needsScript => _action?.value == ConditionAction.runScript;

  /// Змінює подію. Якщо вибрана дія більше не доступна для нової події
  /// (напр. `ACTION_ASK_ACCOMPLISH` без «не звітовано до») — скидаємо її.
  void _changeCase(ConditionOption? value) {
    setState(() {
      _case = value;
      final current = _action;
      final stillAvailable = _availableActions.any(
        (option) => option.value == current?.value,
      );
      if (!stillAvailable) _action = _emptyAction;
    });
  }

  /// Змінює дію.
  void _changeAction(ConditionOption? value) {
    setState(() => _action = value);
  }

  /// Відкриває вибір часу. Початкове значення — вже обране або поточна година.
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _notReportedTill ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() => _notReportedTill = picked);
    }
  }

  /// Час у форматі `HH:mm` (з провідними нулями) — як чекає сервер.
  String _timeString(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _save() async {
    final caseOption = _case;
    final actionOption = _action;
    if (caseOption == null || actionOption == null || _saving) return;

    // Додаткові поля збираємо в extra_data залежно від вибору.
    final extraData = <String, dynamic>{};
    if (caseOption.value == ConditionCase.notReportedTill) {
      final time = _notReportedTill;
      // Без часу правило «не звітовано до» не має сенсу — не зберігаємо.
      if (time == null) return;
      extraData[ConditionField.notReportedTill] = _timeString(time);
    }
    if (actionOption.value == ConditionAction.sendNotify) {
      final message = _message.text.trim();
      if (message.isEmpty) return;
      extraData[ConditionField.message] = message;
    }
    if (actionOption.value == ConditionAction.runScript) {
      final script = _script;
      // Скрипт треба вибрати зі списку, а не лише ввести текст.
      if (script == null) {
        AppNotice.error('habits.conditionScriptRequired'.tr());
        return;
      }
      extraData[ConditionField.script] = script.id;
    }

    setState(() => _saving = true);
    final ok = await _cubit.createCondition(
      objectId: widget.habitId,
      caseValue: caseOption.value,
      action: actionOption.value,
      extraData: extraData.isEmpty ? null : extraData,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('habits.conditionCreated'.tr());
      Navigator.of(context).pop();
    } else {
      AppNotice.error('habits.conditionCreateError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'habits.conditionCreateTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _OptionDropdown(
                      label: 'habits.conditionCase'.tr(),
                      value: _case,
                      options: _cases,
                      onChanged: _changeCase,
                    ),
                    // Поле часу — лише для події «не звітовано до».
                    if (_needsNotReportedTill) ...[
                      const SizedBox(height: 16),
                      _TimeField(
                        label: 'habits.notReportedTill'.tr(),
                        value: _notReportedTill,
                        onTap: _pickTime,
                      ),
                    ],
                    const SizedBox(height: 16),
                    _OptionDropdown(
                      label: 'habits.conditionAction'.tr(),
                      value: _action,
                      options: _availableActions,
                      onChanged: _changeAction,
                    ),
                    // Текст сповіщення — лише для дії «надіслати сповіщення».
                    if (_needsMessage) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _message,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: 'habits.conditionMessage'.tr(),
                        ),
                      ),
                    ],
                    // Вибір скрипта — лише для дії «запустити скрипт».
                    if (_needsScript) ...[
                      const SizedBox(height: 16),
                      _ScriptAutocomplete(
                        value: _script,
                        fetch: (search) =>
                            _repository.fetchHandlers(search: search),
                        onSelected: (v) => setState(() => _script = v),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text('common.save'.tr()),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
}

/// Поле вибору часу: виглядає як текстове поле, по тапу відкриває timepicker.
class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final TimeOfDay? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = value == null
        ? ''
        : '${value!.hour.toString().padLeft(2, '0')}:'
            '${value!.minute.toString().padLeft(2, '0')}';
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.access_time),
        ),
        child: Text(text.isEmpty ? '—' : text),
      ),
    );
  }
}

/// Автокомплит вибору скрипта-обробника (`ACTION_RUN_SCRIPT`).
///
/// Реалізує серверний пошук: по введенню тексту дьоргає `fetch(search)` з
/// невеликою затримкою (debounce), тож запити не летять на кожен символ.
/// Закриває випадаючий список через затримку-«привид», щоб тап по підказці
/// встиг спрацювати. Назовні віддає обраний [Handler] — його `id` іде в
/// `extra_data.script`.
class _ScriptAutocomplete extends StatefulWidget {
  const _ScriptAutocomplete({
    required this.value,
    required this.fetch,
    required this.onSelected,
  });

  final Handler? value;

  /// Серверний пошук скриптів за рядком.
  final Future<List<Handler>> Function(String search) fetch;

  final ValueChanged<Handler?> onSelected;

  @override
  State<_ScriptAutocomplete> createState() => _ScriptAutocompleteState();
}

class _ScriptAutocompleteState extends State<_ScriptAutocomplete> {
  /// Затримка перед запитом на сервер — щоб не слати запит на кожен символ.
  static const Duration _debounce = Duration(milliseconds: 300);

  late final TextEditingController _controller =
      TextEditingController(text: widget.value?.name ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Асинхронно шукає скрипти. Після затримки перевіряє, що текст не змінився,
  /// інакше результат застарілий і повертає порожньо.
  Future<Iterable<Handler>> _options(TextEditingValue value) async {
    final query = value.text;
    await Future<void>.delayed(_debounce);
    if (query != _controller.text) return const [];
    try {
      return await widget.fetch(query);
    } catch (_) {
      return const [];
    }
  }

  /// Вибір скрипта зі списку: зберігаємо вибір і підставляємо назву в поле.
  void _select(Handler? handler) {
    if (handler == null) return;
    _controller.text = handler.name.isEmpty ? handler.path : handler.name;
    widget.onSelected(handler);
  }

  @override
  Widget build(BuildContext context) => Autocomplete<Handler>(
        displayStringForOption: (handler) =>
            handler.name.isEmpty ? handler.path : handler.name,
        optionsBuilder: _options,
        onSelected: _select,
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
            TextField(
          controller: _controller,
          focusNode: focusNode,
          onSubmitted: (_) => onSubmitted(),
          decoration: InputDecoration(
            labelText: 'habits.conditionScript'.tr(),
            suffixIcon: const Icon(Icons.search),
          ),
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280, maxWidth: 360),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final handler = options.elementAt(index);
                  final label =
                      handler.name.isEmpty ? handler.path : handler.name;
                  return ListTile(
                    dense: true,
                    title: Text(label),
                    onTap: () => onSelected(handler),
                  );
                },
              ),
            ),
          ),
        ),
      );
}

/// Випадаючий список варіантів умови: [value] — поточний, [options] — усі.
///
/// Показує `label` (ключ для перекладу), а назовні віддає сам [ConditionOption].
class _OptionDropdown extends StatelessWidget {
  const _OptionDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String label;
  final ConditionOption? value;
  final List<ConditionOption> options;
  final ValueChanged<ConditionOption?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<ConditionOption>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in options)
            DropdownMenuItem(value: option, child: Text(option.label)),
        ],
        onChanged: onChanged,
      );
}
