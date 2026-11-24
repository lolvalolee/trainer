import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/custom_form.dart';
import '../../../../domain/models/extra_field.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/user_exercise.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/extra_field_row.dart';
import '../../../custom_form_module/cubits/custom_forms/custom_forms_cubit.dart';
import '../../cubits/exercises/exercises_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The exercise form — a separate screen shared by creation and editing.
///
/// It saves by itself: "Save" calls the cubit, the screen closes on success and
/// stays with the server's text on failure. An empty [exerciseId] means
/// creation; otherwise it is editing (the exercise is taken from the cubit
/// state by id).
class ExerciseFormScreen extends StatefulWidget {
  const ExerciseFormScreen({super.key, this.exerciseId});

  final int? exerciseId;

  @override
  State<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends State<ExerciseFormScreen> {
  final ExercisesCubit _cubit = Modular.get<ExercisesCubit>();
  final CustomFormsCubit _formsCubit = Modular.get<CustomFormsCubit>();

  /// What the field will send in `name`: not touched / cleared / changed.
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  /// The initial value for [EncryptedTextField] (editing mode).
  LocalizedValue? _initialName;

  /// Free-form `extra_data` fields with a unique id for stable keys.
  final List<_ExtraEntry> _extraFields = [];
  int _nextExtraId = 0;

  /// The chosen custom form — its fields are inserted from it.
  int? _selectedFormId;

  bool _saving = false;

  bool get _isEdit => widget.exerciseId != null;

  @override
  void initState() {
    super.initState();
    final exercise = _findExercise();
    _initialName = exercise?.name;
    // Fill in extra_data when editing an existing exercise.
    final extra = exercise?.extraData;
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
    // The forms are needed for the picker on the extra_data tab. They are
    // loaded here when missing — previous screens are not relied on.
    if (_formsCubit.state is! CustomFormsReady) _formsCubit.load();
  }

  /// Finds the exercise in the cubit state by id (the list is already loaded).
  UserExercise? _findExercise() {
    final id = widget.exerciseId;
    if (id == null) return null;
    final state = _cubit.state;
    if (state is! ExercisesReady) return null;
    for (final exercise in state.exercises) {
      if (exercise.id == id) return exercise;
    }
    return null;
  }

  /// A rough type of an `extra_data` value (for display in the editor).
  ExtraFieldType _inferType(Object? value) {
    if (value is int) return ExtraFieldType.integer;
    if (value is DateTime) return ExtraFieldType.datetime;
    if (value is String && DateTime.tryParse(value) != null) {
      return ExtraFieldType.datetime;
    }
    return ExtraFieldType.string;
  }

  /// Adds the chosen form's fields to `extra_data`.
  ///
  /// `name` and `data_type` come from the form items, `field_label` is used as
  /// the label. Fields whose name already exists are left alone; the rest are
  /// appended to the list.
  void _applyForm(CustomForm form) {
    setState(() {
      _selectedFormId = form.id;
      final existing = {for (final entry in _extraFields) entry.field.name};
      for (final item in form.items) {
        if (item.name.isEmpty || existing.contains(item.name)) continue;
        _extraFields.add(
          _ExtraEntry(
            _nextExtraId++,
            ExtraField(
              name: item.name,
              label: item.fieldLabel,
              type: item.type,
            ),
          ),
        );
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;

    // Filled fields only — empty rows are not added to the map.
    final extraData = <String, dynamic>{
      for (final entry in _extraFields)
        if (entry.field.isFilled)
          entry.field.name.trim(): entry.field.jsonValue,
    };

    final name = _name;

    // Creation: an empty name leaves nothing to save.
    if (!_isEdit && name is! EncryptedValueChanged) return;

    // Editing without touching the name — the previous value is sent as is
    // (`PUT` is a full replacement; without `name` the server would wipe it).
    if (_isEdit && name is EncryptedValueUnchanged && _initialName == null) {
      return;
    }

    setState(() => _saving = true);
    final ok = _isEdit
        ? await _cubit.update(
            id: widget.exerciseId!,
            value: name is EncryptedValueChanged ? name.value.value : null,
            keys: name is EncryptedValueChanged ? name.value.keys : null,
            clearName: name is EncryptedValueCleared,
            keepName:
                name is EncryptedValueUnchanged ? _initialName?.toJson() : null,
            extraData: extraData,
          )
        : await _cubit.add(
            value: (name as EncryptedValueChanged).value.value,
            keys: name.value.keys ?? const [],
            extraData: extraData,
          );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('common.unknownError'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: AppPage(
          title:
              (_isEdit ? 'exercises.editTitle' : 'exercises.createTitle').tr(),
          bottom: TabBar(
            tabs: [
              Tab(text: 'exercises.tabBasic'.tr()),
              Tab(text: 'exercises.tabExtra'.tr()),
            ],
          ),
          child: Column(
            children: [
              Expanded(
                child: TabBarView(
                  children: [
                    _basicTab(),
                    _extraTab(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // The save button is shared, at the bottom, outside the tabs.
              SubmitButton(
                label: 'common.save'.tr(),
                saving: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      );

  /// The first tab — everything except `extra_data`: the name and key
  /// selection.
  Widget _basicTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The encrypted field + key selection — together, as one block.
            // Editing without a key password makes the field disabled; the text
            // is not overwritten.
            EncryptedTextField(
              label: 'exercises.name'.tr(),
              initialValue: _initialName,
              autofocus: !_isEdit,
              enabled: !_saving,
              textInputAction: TextInputAction.done,
              onChanged: (v) => setState(() => _name = v),
            ),
          ],
        ),
      );

  /// The second tab — free-form `extra_data`.
  Widget _extraTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The picker watches the cubit state: the forms load in this
            // screen's initState, so the list appears as soon as they arrive.
            BlocBuilder<CustomFormsCubit, CustomFormsState>(
              bloc: _formsCubit,
              builder: (context, state) {
                final forms = state is CustomFormsReady
                    ? state.forms
                    : const <CustomForm>[];
                return _FormPicker(
                  forms: forms,
                  selectedId: _selectedFormId,
                  onSelected: _applyForm,
                );
              },
            ),
            const SizedBox(height: 8),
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
              onRemove: (index) => setState(() => _extraFields.removeAt(index)),
            ),
          ],
        ),
      );
}

/// The custom form picker — the first field of the extra data tab.
///
/// Shows decrypted form names; the parent applies the choice ([onSelected]).
/// Shown **always** (right when the tab is opened); with no forms it stays
/// disabled with a hint.
class _FormPicker extends StatelessWidget {
  const _FormPicker({
    required this.forms,
    required this.selectedId,
    required this.onSelected,
  });

  final List<CustomForm> forms;
  final int? selectedId;
  final ValueChanged<CustomForm> onSelected;

  @override
  Widget build(BuildContext context) {
    final hasForms = forms.isNotEmpty;

    return DropdownButtonFormField<int>(
      // The value is the form id; the name is shown decrypted.
      initialValue: hasForms ? selectedId : null,
      isDense: true,
      decoration: InputDecoration(
        labelText: 'exercises.selectForm'.tr(),
        isDense: true,
      ),
      hint: Text(
        hasForms ? 'exercises.selectFormHint'.tr() : 'customForms.empty'.tr(),
      ),
      items: [
        for (final form in forms)
          DropdownMenuItem(
            value: form.id,
            child: DecipheredText(
              value: form.name,
              emptyText: 'common.noName'.tr(),
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: hasForms
          ? (id) {
              if (id == null) return;
              for (final form in forms) {
                if (form.id == id) {
                  onSelected(form);
                  return;
                }
              }
            }
          : null,
    );
  }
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
