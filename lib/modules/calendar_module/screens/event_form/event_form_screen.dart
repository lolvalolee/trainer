import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../domain/models/event.dart';
import '../../../../domain/models/extra_field.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../utils/timezone_iso.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/datetime_field.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../../widgets/app_core/extra_field_row.dart';
import '../../../core/auth_cubit.dart';
import '../../cubits/event_form/event_form_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The event form — creation and editing on one screen.
///
/// Fields: `title` (encrypted — `TextField` plus key selection), `start`,
/// `end`, `regular_event` (regular event pick) and `extra_data` (free-form
/// fields). An empty [eventId] means creation; otherwise it is editing and
/// [EventFormCubit] loads the event by id.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key, this.eventId, this.regularEventId});

  /// The event to edit; `null` means creation mode.
  final int? eventId;

  /// A preselected regular event (when coming from its screen).
  final int? regularEventId;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final EventFormCubit _cubit = Modular.get<EventFormCubit>();
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// The regular event repository — only for the `regular_event` field's list.
  /// Declared in the calendar module (see `CalendarModule`).
  late final RegularEventRepository _regularEvents =
      Modular.get<RegularEventRepository>();

  /// What the form fields will send in `title`: not touched / cleared /
  /// changed.
  EncryptedFieldValue _title = const EncryptedValueUnchanged();

  /// The initial value for [EncryptedTextField] (in editing mode).
  LocalizedValue? _initialTitle;

  /// Free-form `extra_data` fields with a unique id for stable keys.
  final List<_ExtraEntry> _extraFields = [];
  int _nextExtraId = 0;

  /// The picked time in **local** components; the ISO string with an offset is
  /// built on save, like `AssignToMainPageTab` does.
  DateTime? _start;
  DateTime? _end;

  /// The chosen regular event (id).
  int? _regularEventId;

  /// The regular event list for the dropdown.
  List<RegularEvent> _regularEventOptions = const [];

  bool _saving = false;

  /// Whether the fields were already filled from the loaded event (so it is
  /// not done twice).
  bool _filled = false;

  /// The original values — to tell whether `start`/`end`/`regular_event`
  /// changed relative to what came from the server (`PATCH` sends only the
  /// diff).
  String? _initialStart;
  String? _initialEnd;
  int? _initialRegularEvent;

  bool get _isEdit => widget.eventId != null;

  @override
  void initState() {
    super.initState();
    _regularEventId = widget.regularEventId;
    _loadRegularEvents();
    if (_isEdit) {
      _cubit.load(widget.eventId!);
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  /// Loads the regular events for the `regular_event` field.
  Future<void> _loadRegularEvents() async {
    try {
      final events = await _regularEvents.fetchEvents();
      if (!mounted) return;
      setState(() => _regularEventOptions = events);
    } catch (_) {
      // The field is simply left empty — the event can still be saved.
    }
  }

  /// Fills the fields from the event (once, in editing mode).
  void _fillFrom(Event event) {
    if (_filled) return;
    _filled = true;

    _initialTitle = event.title;
    _start = _parse(event.start);
    _end = _parse(event.end);
    _regularEventId ??= event.regularEvent;
    _initialStart = event.start;
    _initialEnd = event.end;
    _initialRegularEvent = event.regularEvent;

    final extra = event.extraData;
    if (extra != null) {
      for (final entry in extra.entries) {
        _extraFields.add(
          _ExtraEntry(
            _nextExtraId++,
            ExtraField(
              name: entry.key,
              type: _inferType(entry.value),
              rawValue: '${entry.value}',
            ),
          ),
        );
      }
    }
  }

  DateTime? _parse(String? iso) => iso == null ? null : DateTime.tryParse(iso);

  /// ISO with the profile timezone offset, or `null` when no time is picked.
  String? _iso(DateTime? value) =>
      value == null ? null : toIsoWithTimezone(value, _auth.state.user?.timezone);

  /// A rough type of an `extra_data` value (for display in the editor).
  ExtraFieldType _inferType(Object? value) {
    if (value is int) return ExtraFieldType.integer;
    if (value is String && DateTime.tryParse(value) != null) {
      return ExtraFieldType.datetime;
    }
    return ExtraFieldType.string;
  }

  Future<void> _save() async {
    if (_saving) return;

    // Empty (whitespace only) sends `title: null`; the server decides whether
    // to accept it and its `detail` is shown. No wording of our own.
    // `null` here means "cleared", while `EncryptedValueUnchanged` means "not
    // touched": such a field does not enter a `PATCH` body at all.
    final titleValue = _title;
    final Map<String, dynamic>? title =
        titleValue is EncryptedValueChanged ? titleValue.value.toJson() : null;

    if (_start == null) {
      AppNotice.error('calendar.pickStart'.tr());
      return;
    }
    final end = _end;
    if (end != null && end.isBefore(_start!)) {
      AppNotice.error('calendar.endBeforeStart'.tr());
      return;
    }

    // Filled fields only — empty rows are not added to the map.
    final extraData = <String, dynamic>{
      for (final entry in _extraFields)
        if (entry.field.isFilled)
          entry.field.name.trim(): entry.field.jsonValue,
    };

    final start = _iso(_start)!;
    final endIso = _iso(end);

    setState(() => _saving = true);

    final Event? saved;
    if (_isEdit) {
      // `PATCH` is a diff: only what actually changed is sent.
      saved = await _cubit.update(
        id: widget.eventId!,
        title: titleValue is EncryptedValueUnchanged ? null : title,
        clearTitle: titleValue is EncryptedValueCleared,
        start: start != _initialStart ? start : null,
        end: endIso != _initialEnd ? endIso : null,
        regularEvent:
            _regularEventId != _initialRegularEvent ? _regularEventId : null,
        extraData: extraData,
      );
    } else {
      saved = await _cubit.create(
        title: title,
        start: start,
        end: endIso,
        regularEvent: _regularEventId,
        extraData: extraData,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    if (saved != null) {
      AppNotice.success(
        (_isEdit ? 'calendar.updated' : 'calendar.created').tr(),
      );
      Navigator.of(context).pop(saved);
    } else {
      AppNotice.error(_cubit.error ?? 'common.unknownError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<EventFormCubit, EventFormState>(
        bloc: _cubit,
        builder: (context, state) {
          if (state is EventFormReady) _fillFrom(state.event);

          return AppPage(
            title: _isEdit
                ? 'calendar.editTitle'.tr()
                : 'calendar.createTitle'.tr(),
            child: switch (state) {
              EventFormLoading() => const Center(child: CircularProgressIndicator()),
              EventFormFailed(:final message) => AppMessage(
                  icon: Icons.error_outline,
                  title: 'common.unknownError'.tr(),
                  subtitle: message,
                  actionLabel: 'common.retry'.tr(),
                  onAction: () => _cubit.load(widget.eventId!),
                ),
              _ => _form(),
            },
          );
        },
      );

  Widget _form() => Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // The encrypted field — all the logic is in
                  // `EncryptedTextField` (disabled without a password, no
                  // placeholder written, diffing).
                  EncryptedTextField(
                    label: 'common.name'.tr(),
                    initialValue: _initialTitle,
                    autofocus: !_isEdit,
                    enabled: !_saving,
                    onChanged: (v) => setState(() => _title = v),
                  ),
                  const SizedBox(height: 16),
                  DateTimeField(
                    label: 'calendar.start'.tr(),
                    value: _start?.toIso8601String() ?? '',
                    onChanged: (v) => setState(() => _start = _parse(v)),
                  ),
                  const SizedBox(height: 16),
                  DateTimeField(
                    label: 'calendar.end'.tr(),
                    value: _end?.toIso8601String() ?? '',
                    onChanged: (v) => setState(() => _end = _parse(v)),
                  ),
                  const SizedBox(height: 16),
                  _RegularEventPicker(
                    events: _regularEventOptions,
                    selectedId: _regularEventId,
                    onSelected: (id) =>
                        setState(() => _regularEventId = id),
                  ),
                  const SizedBox(height: 16),
                  _ExtraFieldsEditor(
                    entries: _extraFields,
                    onChanged: (index, field) => setState(
                      () => _extraFields[index] =
                          _extraFields[index].copyWith(field: field),
                    ),
                    onAdd: () => setState(
                      () => _extraFields.add(
                        _ExtraEntry(_nextExtraId++, const ExtraField()),
                      ),
                    ),
                    onRemove: (index) =>
                        setState(() => _extraFields.removeAt(index)),
                  ),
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
      );
}

/// The regular event picker (`regular_event`).
///
/// Shows decrypted titles; "— not linked —" clears the field.
class _RegularEventPicker extends StatelessWidget {
  const _RegularEventPicker({
    required this.events,
    required this.selectedId,
    required this.onSelected,
  });

  final List<RegularEvent> events;

  /// The chosen id; `null` means not linked to anything.
  final int? selectedId;
  final ValueChanged<int?> onSelected;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int?>(
        initialValue: selectedId,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'calendar.regularEvent'.tr(),
          isDense: true,
        ),
        items: [
          DropdownMenuItem<int?>(
            value: null,
            child: Text('calendar.notLinked'.tr()),
          ),
          for (final event in events)
            DropdownMenuItem<int?>(
              value: event.id,
              child: DecipheredText(
                value: event.name,
                emptyText: 'common.noName'.tr(),
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        onChanged: onSelected,
      );
}

/// An `extra_data` row with a unique id for a stable list key.
class _ExtraEntry {
  const _ExtraEntry(this.uid, this.field);

  final int uid;
  final ExtraField field;

  _ExtraEntry copyWith({ExtraField? field}) =>
      _ExtraEntry(uid, field ?? this.field);
}

/// The editor for free-form `extra_data`.
class _ExtraFieldsEditor extends StatelessWidget {
  const _ExtraFieldsEditor({
    required this.entries,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
  });

  final List<_ExtraEntry> entries;
  final void Function(int index, ExtraField field) onChanged;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'extraData.title'.tr(),
              style: Theme.of(context).textTheme.labelSmall,
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'common.add'.tr(),
              onPressed: onAdd,
            ),
          ],
        ),
        for (var i = 0; i < entries.length; i++)
          ExtraFieldRow(
            key: ValueKey(entries[i].uid),
            field: entries[i].field,
            onChanged: (field) => onChanged(i, field),
            onRemove: () => onRemove(i),
          ),
      ],
    );
  }
}
