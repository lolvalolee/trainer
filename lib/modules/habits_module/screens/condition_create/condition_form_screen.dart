import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/habit_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/handler.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/habit_detail/habit_detail_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// Form that creates a condition for a habit.
///
/// Two dropdowns — the event (`case`) and the action (`action`). Options come
/// from the constants ([ConditionCase], [ConditionAction]); for a habit that
/// is [ConditionCase.habit]. The default action is the empty one (a rule with
/// no action). Depending on the choice extra fields are shown:
/// - `CASE_NOT_REPORTED_TILL` → a time field (`extra_data.not_reported_till`);
/// - `ACTION_SEND_NOTIFY` → a text field (`extra_data.message`);
/// - `ACTION_RUN_SCRIPT` → script selection from `/api/handler/`
///   (`extra_data.script`).
/// The cubit fills in the section and `content_type` itself.
class ConditionFormScreen extends StatefulWidget {
  const ConditionFormScreen({super.key, required this.habitId});

  /// Id of the habit — sent as the condition's `object_id`.
  final int habitId;

  @override
  State<ConditionFormScreen> createState() => _ConditionFormScreenState();
}

class _ConditionFormScreenState extends State<ConditionFormScreen> {
  final HabitDetailCubit _cubit = Modular.get<HabitDetailCubit>();
  final HabitRepository _repository = Modular.get<HabitRepository>();

  /// Event options (the default candidate is the first one).
  final List<ConditionOption> _cases = ConditionCase.habit;

  /// The empty action — a rule with no action. First in the list, the default.
  static const ConditionOption _emptyAction = ConditionOption('', '');

  ConditionOption? _case;
  ConditionOption? _action;

  /// The time for `CASE_NOT_REPORTED_TILL` — shown only for that event.
  TimeOfDay? _notReportedTill;

  /// Notification text for `ACTION_SEND_NOTIFY`.
  final TextEditingController _message = TextEditingController();

  /// The selected script for `ACTION_RUN_SCRIPT` (its `id` goes to extra_data).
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

  /// Whether "not reported till" is chosen — the time field depends on it.
  bool get _needsNotReportedTill =>
      _case?.value == ConditionCase.notReportedTill;

  /// Actions for the dropdown, depending on the chosen event.
  ///
  /// Basically the empty one plus all shared actions. For the "not reported
  /// till" event `ACTION_ASK_ACCOMPLISH` is added as well.
  List<ConditionOption> get _availableActions => [
        _emptyAction,
        ...ConditionAction.all,
        if (_needsNotReportedTill) ...ConditionAction.notReportedTill,
      ];

  /// Whether "send notification" is chosen — the text field depends on it.
  bool get _needsMessage => _action?.value == ConditionAction.sendNotify;

  /// Whether "run script" is chosen — the script selection depends on it.
  bool get _needsScript => _action?.value == ConditionAction.runScript;

  /// Changes the event. If the chosen action is no longer available for the new
  /// event (e.g. `ACTION_ASK_ACCOMPLISH` without "not reported till") it is
  /// reset.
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

  /// Changes the action.
  void _changeAction(ConditionOption? value) {
    setState(() => _action = value);
  }

  /// Opens the time picker. The initial value is the chosen one or now.
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _notReportedTill ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() => _notReportedTill = picked);
    }
  }

  /// Time as `HH:mm` (zero-padded) — as the server expects.
  String _timeString(TimeOfDay time) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  Future<void> _save() async {
    final caseOption = _case;
    final actionOption = _action;
    if (caseOption == null || actionOption == null || _saving) return;

    // Extra fields are collected into extra_data depending on the choice.
    final extraData = <String, dynamic>{};
    if (caseOption.value == ConditionCase.notReportedTill) {
      final time = _notReportedTill;
      // Without a time the "not reported till" rule makes no sense — do not
      // save.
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
      // The script must be picked from the list, not just typed in.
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
                    // The time field — only for the "not reported till" event.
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
                    // Notification text — only for the "send notification" action.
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
                    // Script selection — only for the "run script" action.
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

/// A time field: looks like a text field, opens the time picker on tap.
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

/// Autocomplete for picking a handler script (`ACTION_RUN_SCRIPT`).
///
/// Server-side search: on typing it calls `fetch(search)` with a small delay
/// (debounce), so requests do not fly on every character. The dropdown is
/// closed after a ghost delay so a tap on a suggestion has time to register.
/// Emits the selected [Handler] — its `id` goes to `extra_data.script`.
class _ScriptAutocomplete extends StatefulWidget {
  const _ScriptAutocomplete({
    required this.value,
    required this.fetch,
    required this.onSelected,
  });

  final Handler? value;

  /// Server-side script search by a query string.
  final Future<List<Handler>> Function(String search) fetch;

  final ValueChanged<Handler?> onSelected;

  @override
  State<_ScriptAutocomplete> createState() => _ScriptAutocompleteState();
}

class _ScriptAutocompleteState extends State<_ScriptAutocomplete> {
  /// The delay before a server request — so it is not sent on every character.
  static const Duration _debounce = Duration(milliseconds: 300);

  late final TextEditingController _controller =
      TextEditingController(text: widget.value?.name ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Searches scripts asynchronously. After the delay it checks that the text
  /// has not changed; otherwise the result is stale and it returns empty.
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

  /// Picking a script from the list: stores the choice and fills in the name.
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

/// The dropdown of condition options: [value] is the current, [options] all.
///
/// Shows `label` (a translation key) and emits the [ConditionOption] itself.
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
