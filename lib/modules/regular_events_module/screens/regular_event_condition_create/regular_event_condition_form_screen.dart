import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/handler.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/regular_event_detail/regular_event_detail_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// Форма створення умови (condition) для регулярної події.
///
/// Два випадаючих списки — подія (`case`) і дія (`action`). Події беруться з
/// [ConditionCase.eventRegular] (секція `SECTION_EVENT_REGULAR`), дії — зі
/// спільних [ConditionAction.all]. Залежно від вибору показуємо додаткові поля:
/// - `CASE_NOT_STARTED` → час (`extra_data.to`);
/// - `CASE_REGULAR_EVENT_POST_FINISHED` → час (`extra_data.duration`,
///   секунди від початку доби);
/// - `CASE_ONGOING_DURATION_GREATER` → тривалість у хвилинах
///   (`extra_data.duration`, **ціле число секунд** — сервер приймає тільки
///   `int`);
/// - `ACTION_SEND_NOTIFY` → текст (`extra_data.message`);
/// - `ACTION_RUN_SCRIPT` → вибір скрипта (`extra_data.script`).
///
/// Секцію та `content_type` підставляє кубіт/репозиторій.
class RegularEventConditionFormScreen extends StatefulWidget {
  const RegularEventConditionFormScreen({
    super.key,
    required this.eventId,
  });

  /// Id регулярної події — піде як `object_id` умови.
  final int eventId;

  @override
  State<RegularEventConditionFormScreen> createState() =>
      _RegularEventConditionFormScreenState();
}

class _RegularEventConditionFormScreenState
    extends State<RegularEventConditionFormScreen> {
  final RegularEventDetailCubit _cubit = Modular.get<RegularEventDetailCubit>();
  final RegularEventRepository _repository =
      Modular.get<RegularEventRepository>();

  /// Варіанти подій регулярної події.
  final List<ConditionOption> _cases = ConditionCase.eventRegular;

  /// Порожня дія — правило без дії. Стоїть першою і обрана за замовчуванням.
  static const ConditionOption _emptyAction = ConditionOption('', '');

  ConditionOption? _case;
  ConditionOption? _action;

  /// Текст сповіщення для `ACTION_SEND_NOTIFY`.
  final TextEditingController _message = TextEditingController();

  /// Обраний скрипт для `ACTION_RUN_SCRIPT` (його `id` іде в extra_data).
  Handler? _script;

  /// Усі скрипти-обробники для випадаючого списку.
  List<Handler> _scripts = const [];

  /// Чи вантажаться скрипти (для стану поля).
  bool _scriptsLoading = false;

  /// Час «till» для `CASE_NOT_STARTED` — іде в `extra_data.to`.
  TimeOfDay? _till;

  /// Час для `CASE_REGULAR_EVENT_POST_FINISHED`.
  ///
  /// Іде в `extra_data.duration` **цілими секундами** (секунди від початку
  /// доби): сервер рахує `now - end - duration` і порівнює з вікном
  /// спрацювання.
  TimeOfDay? _duration;

  /// Тривалість для `CASE_ONGOING_DURATION_GREATER` у **хвилинах**.
  ///
  /// Іде в `extra_data.duration` цілими секундами (`хвилини * 60`): сервер
  /// приймає тільки `int`, а «тривалість більше ніж 15 хвилин» — це те, що
  /// людина реально вводить, а не секунди від початку доби.
  final TextEditingController _ongoingDuration = TextEditingController();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _case = _cases.isNotEmpty ? _cases.first : null;
    _action = _emptyAction;
    _loadScripts();
  }

  /// Тягне список скриптів для випадаючого списку `ACTION_RUN_SCRIPT`.
  Future<void> _loadScripts() async {
    setState(() => _scriptsLoading = true);
    try {
      final scripts = await _repository.fetchHandlers();
      if (!mounted) return;
      setState(() {
        _scripts = scripts;
        _scriptsLoading = false;
        // Обраного скрипта могло не стати — скидаємо вибір.
        if (_script != null &&
            !scripts.any((script) => script.id == _script!.id)) {
          _script = null;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _scripts = const [];
        _scriptsLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _message.dispose();
    _ongoingDuration.dispose();
    super.dispose();
  }

  /// Дії для випадаючого списку: порожня + усі загальні.
  List<ConditionOption> get _availableActions => [
        _emptyAction,
        ...ConditionAction.all,
      ];

  /// Чи обрано дію «надіслати сповіщення» — від цього залежить поле тексту.
  bool get _needsMessage => _action?.value == ConditionAction.sendNotify;

  /// Чи обрано дію «запустити скрипт» — від цього залежить вибір скрипта.
  bool get _needsScript => _action?.value == ConditionAction.runScript;

  /// Чи обрано подію «не запущено» — тоді показуємо поле часу `till`.
  bool get _needsTill => _case?.value == ConditionCase.notStarted;

  /// Чи обрано подію «завершено, але не повідомлено» — тоді показуємо поле
  /// часу `duration`.
  bool get _needsDuration =>
      _case?.value == ConditionCase.regularEventPostFinished;

  /// Чи обрано подію «тривалість більша за» — тоді показуємо поле хвилин.
  bool get _needsOngoingDuration =>
      _case?.value == ConditionCase.ongoingDurationGreater;

  /// Відкриває вибір часу. Початкове значення — вже обране або поточна година.
  Future<void> _pickTill() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _till ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() => _till = picked);
    }
  }

  /// Вибір часу для `CASE_REGULAR_EVENT_POST_FINISHED`
  /// (`extra_data.duration`).
  Future<void> _pickDuration() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _duration ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() => _duration = picked);
    }
  }

  /// Час у **секундах від початку доби** — як чекає сервер у `duration`.
  int _secondsOfDay(TimeOfDay time) => time.hour * 3600 + time.minute * 60;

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

    final extraData = <String, dynamic>{};
    if (caseOption.value == ConditionCase.notStarted) {
      final till = _till;
      // Правило «не запущено до» без часу не має сенсу — не зберігаємо.
      if (till == null) {
        AppNotice.error('Виберить час');
        return;
      }
      extraData[ConditionField.to] = _timeString(till);
    }
    if (caseOption.value == ConditionCase.regularEventPostFinished) {
      final duration = _duration;
      // Час без значення не має сенсу — не зберігаємо.
      if (duration == null) {
        AppNotice.error('Виберить час');
        return;
      }
      extraData[ConditionField.duration] = _secondsOfDay(duration);
    }
    if (caseOption.value == ConditionCase.ongoingDurationGreater) {
      // Хвилини з поля → цілі секунди: `extra_data` приймає тільки скаляр, а
      // сервер — тільки `int`.
      final minutes = int.tryParse(_ongoingDuration.text.trim());
      if (minutes == null || minutes <= 0) {
        AppNotice.error('Введіть тривалість у хвилинах');
        return;
      }
      extraData[ConditionField.duration] = minutes * 60;
    }
    if (actionOption.value == ConditionAction.sendNotify) {
      final message = _message.text.trim();
      if (message.isEmpty) return;
      extraData[ConditionField.message] = message;
    }
    if (actionOption.value == ConditionAction.runScript) {
      final script = _script;
      if (script == null) {
        AppNotice.error('Виберить скрипт зі списку');
        return;
      }
      extraData[ConditionField.script] = script.id;
    }

    setState(() => _saving = true);
    final ok = await _cubit.createCondition(
      id: widget.eventId,
      caseValue: caseOption.value,
      action: actionOption.value,
      extraData: extraData.isEmpty ? null : extraData,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('Умову створено');
      Navigator.of(context).pop();
    } else {
      // Текст с сервера, своих фраз не придумываем.
      AppNotice.error(_cubit.takeConditionError() ?? 'common.unknownError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Нова умова',
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _OptionDropdown(
                      label: 'Подія',
                      value: _case,
                      options: _cases,
                      onChanged: (value) => setState(() => _case = value),
                    ),
                    // Поле часу — лише для події «не запущено».
                    if (_needsTill) ...[
                      const SizedBox(height: 16),
                      _TimeField(
                        label: 'До часу',
                        value: _till,
                        onTap: _pickTill,
                      ),
                    ],
                    // Тривалість у хвилинах — лише для події «тривалість
                    // більша за».
                    if (_needsOngoingDuration) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _ongoingDuration,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Тривалість, хвилин',
                          suffixText: 'хв',
                        ),
                      ),
                    ],
                    // Поле часу — лише для події «завершено, але не
                    // повідомлено».
                    if (_needsDuration) ...[
                      const SizedBox(height: 16),
                      _TimeField(
                        label: 'Час',
                        value: _duration,
                        onTap: _pickDuration,
                      ),
                    ],
                    const SizedBox(height: 16),
                    _OptionDropdown(
                      label: 'Дія',
                      value: _action,
                      options: _availableActions,
                      onChanged: (value) => setState(() => _action = value),
                    ),
                    if (_needsMessage) ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _message,
                        minLines: 1,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Текст сповіщення',
                        ),
                      ),
                    ],
                    if (_needsScript) ...[
                      const SizedBox(height: 16),
                      _ScriptDropdown(
                        value: _script,
                        scripts: _scripts,
                        loading: _scriptsLoading,
                        onChanged: (v) => setState(() => _script = v),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SubmitButton(
              label: 'common.save'.tr(),
              saving: _saving,
              onPressed: _saving ? null : _save,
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

/// Випадаючий список скриптів-обробників (`ACTION_RUN_SCRIPT`).
///
/// Скрипти вантажить форма й передає сюди. Поки список вантажиться — поле
/// вимкнене. Назовні віддає обраний [Handler] (його `id` іде в extra_data).
class _ScriptDropdown extends StatelessWidget {
  const _ScriptDropdown({
    required this.value,
    required this.scripts,
    required this.loading,
    required this.onChanged,
  });

  final Handler? value;
  final List<Handler> scripts;
  final bool loading;
  final ValueChanged<Handler?> onChanged;

  /// Підпис скрипта: назва, а якщо порожня — шлях.
  String _label(Handler handler) =>
      handler.name.isEmpty ? handler.path : handler.name;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<Handler>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Скрипт',
          suffixIcon: loading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : null,
        ),
        items: [
          for (final handler in scripts)
            DropdownMenuItem(value: handler, child: Text(_label(handler))),
        ],
        onChanged: loading || scripts.isEmpty ? null : onChanged,
      );
}

/// Випадаючий список варіантів умови.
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
