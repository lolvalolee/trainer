import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/handler.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/duration_field.dart';
import '../../cubits/regular_event_detail/regular_event_detail_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// Form that creates a condition for a regular event.
///
/// Two dropdowns — the event (`case`) and the action (`action`). Events come
/// from [ConditionCase.eventRegular] (section `SECTION_EVENT_REGULAR`),
/// actions from the shared [ConditionAction.all]. Depending on the choice extra
/// fields are shown:
/// - `CASE_NOT_STARTED` → time (`extra_data.to`);
/// - `CASE_REGULAR_EVENT_POST_FINISHED` → time (`extra_data.duration`,
///   seconds since midnight);
/// - `CASE_ONGOING_DURATION_GREATER` → duration
///   (`extra_data.duration`, **whole seconds** — the server takes `int` only);
/// - `ACTION_SEND_NOTIFY` → text (`extra_data.message`);
/// - `ACTION_RUN_SCRIPT` → script selection (`extra_data.script`).
///
/// The section and `content_type` are filled in by the cubit/repository.
class RegularEventConditionFormScreen extends StatefulWidget {
  const RegularEventConditionFormScreen({
    super.key,
    required this.eventId,
  });

  /// Id of the regular event — sent as the condition's `object_id`.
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

  /// The event options of a regular event.
  final List<ConditionOption> _cases = ConditionCase.eventRegular;

  /// The empty action — a rule with no action. First in the list, the default.
  static const ConditionOption _emptyAction = ConditionOption('', '');

  ConditionOption? _case;
  ConditionOption? _action;

  /// Notification text for `ACTION_SEND_NOTIFY`.
  final TextEditingController _message = TextEditingController();

  /// The selected script for `ACTION_RUN_SCRIPT` (its `id` goes to extra_data).
  Handler? _script;

  /// All handler scripts for the dropdown.
  List<Handler> _scripts = const [];

  /// Whether the scripts are loading (the field state).
  bool _scriptsLoading = false;

  /// The "till" time for `CASE_NOT_STARTED` — goes to `extra_data.to`.
  TimeOfDay? _till;

  /// The time for `CASE_REGULAR_EVENT_POST_FINISHED`.
  ///
  /// Goes to `extra_data.duration` as **whole seconds** (seconds since
  /// midnight): the server computes `now - end - duration` and compares it
  /// with the trigger window.
  TimeOfDay? _duration;

  /// The duration for `CASE_ONGOING_DURATION_GREATER`: days, hours, minutes.
  ///
  /// [DurationField] does the arithmetic; here it is only converted into
  /// `extra_data.duration` — **whole seconds** (`Duration.inSeconds`), as the
  /// server expects.
  Duration _ongoingDuration = Duration.zero;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _case = _cases.isNotEmpty ? _cases.first : null;
    _action = _emptyAction;
    _loadScripts();
  }

  /// Pulls the script list for the `ACTION_RUN_SCRIPT` dropdown.
  Future<void> _loadScripts() async {
    setState(() => _scriptsLoading = true);
    try {
      final scripts = await _repository.fetchHandlers();
      if (!mounted) return;
      setState(() {
        _scripts = scripts;
        _scriptsLoading = false;
        // The selected script may be gone — reset the choice.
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
    super.dispose();
  }

  /// Actions for the dropdown: the empty one plus all shared ones.
  List<ConditionOption> get _availableActions => [
        _emptyAction,
        ...ConditionAction.all,
      ];

  /// Whether "send notification" is chosen — the text field depends on it.
  bool get _needsMessage => _action?.value == ConditionAction.sendNotify;

  /// Whether "run script" is chosen — the script selection depends on it.
  bool get _needsScript => _action?.value == ConditionAction.runScript;

  /// Whether "not started" is chosen — the `till` time field is shown then.
  bool get _needsTill => _case?.value == ConditionCase.notStarted;

  /// Whether "finished but not notified" is chosen — the `duration` time field
  /// is shown then.
  bool get _needsDuration =>
      _case?.value == ConditionCase.regularEventPostFinished;

  /// Whether "duration greater than" is chosen — the duration field is shown
  /// then.
  bool get _needsOngoingDuration =>
      _case?.value == ConditionCase.ongoingDurationGreater;

  /// Opens the time picker. The initial value is the chosen one or now.
  Future<void> _pickTill() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _till ?? TimeOfDay.now(),
    );
    if (picked != null && mounted) {
      setState(() => _till = picked);
    }
  }

  /// Time picking for `CASE_REGULAR_EVENT_POST_FINISHED`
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

  /// Time in **seconds since midnight** — as the server expects in `duration`.
  int _secondsOfDay(TimeOfDay time) => time.hour * 3600 + time.minute * 60;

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

    final extraData = <String, dynamic>{};
    if (caseOption.value == ConditionCase.notStarted) {
      final till = _till;
      // The rule "not started before" makes no sense without a time — do not
      // save.
      if (till == null) {
        AppNotice.error('conditions.pickTime'.tr());
        return;
      }
      extraData[ConditionField.to] = _timeString(till);
    }
    if (caseOption.value == ConditionCase.regularEventPostFinished) {
      final duration = _duration;
      // A time without a value makes no sense — do not save.
      if (duration == null) {
        AppNotice.error('conditions.pickTime'.tr());
        return;
      }
      extraData[ConditionField.duration] = _secondsOfDay(duration);
    }
    if (caseOption.value == ConditionCase.ongoingDurationGreater) {
      // The field does days + hours + minutes; a ready `Duration` arrives
      // here. The server takes `int` seconds.
      final seconds = _ongoingDuration.inSeconds;
      if (seconds <= 0) {
        AppNotice.error('conditions.durationRequired'.tr());
        return;
      }
      extraData[ConditionField.duration] = seconds;
    }
    if (actionOption.value == ConditionAction.sendNotify) {
      final message = _message.text.trim();
      if (message.isEmpty) return;
      extraData[ConditionField.message] = message;
    }
    if (actionOption.value == ConditionAction.runScript) {
      final script = _script;
      if (script == null) {
        AppNotice.error('conditions.scriptRequired'.tr());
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
      AppNotice.success('conditions.created'.tr());
      Navigator.of(context).pop();
    } else {
      // The text from the server; no wording of our own.
      AppNotice.error(_cubit.takeConditionError() ?? 'common.unknownError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'conditions.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _OptionDropdown(
                      label: 'conditions.case'.tr(),
                      value: _case,
                      options: _cases,
                      onChanged: (value) => setState(() => _case = value),
                    ),
                    // The time field — only for the "not started" event.
                    if (_needsTill) ...[
                      const SizedBox(height: 16),
                      _TimeField(
                        label: 'conditions.till'.tr(),
                        value: _till,
                        onTap: _pickTill,
                      ),
                    ],
                    // Duration in days/hours/minutes — only for the
                    // "duration greater than" event.
                    if (_needsOngoingDuration) ...[
                      const SizedBox(height: 16),
                      DurationField(
                        label: 'common.duration'.tr(),
                        initial: _ongoingDuration,
                        onChanged: (value) =>
                            setState(() => _ongoingDuration = value),
                      ),
                    ],
                    // The time field — only for the "finished but not
                    // notified" event.
                    if (_needsDuration) ...[
                      const SizedBox(height: 16),
                      _TimeField(
                        label: 'common.time'.tr(),
                        value: _duration,
                        onTap: _pickDuration,
                      ),
                    ],
                    const SizedBox(height: 16),
                    _OptionDropdown(
                      label: 'conditions.action'.tr(),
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
                        decoration: InputDecoration(
                          labelText: 'conditions.message'.tr(),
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

/// The handler script dropdown (`ACTION_RUN_SCRIPT`).
///
/// The form loads the scripts and passes them here. While the list is loading
/// the field is disabled. Emits the selected [Handler] (its `id` goes to
/// extra_data).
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

  /// Script label: the name, or the path when the name is empty.
  String _label(Handler handler) =>
      handler.name.isEmpty ? handler.path : handler.name;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<Handler>(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'conditions.script'.tr(),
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

/// The dropdown of condition options.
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
