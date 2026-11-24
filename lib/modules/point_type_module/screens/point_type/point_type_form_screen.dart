import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/custom_form.dart';
import '../../../../domain/models/extra_field.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/point_type.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/extra_field_row.dart';
import '../../../custom_form_module/cubits/custom_forms/custom_forms_cubit.dart';
import '../../cubits/point_type_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The point type form — a separate screen shared by creation and editing.
///
/// It saves by itself: "Save" calls the cubit, the screen closes on success and
/// stays with the server's text on failure. An empty [pointTypeId] means
/// creation; otherwise it is editing (the type is taken from the cubit state by
/// id).
///
/// Two tabs, as in the exercise form:
/// - **Basic** — the name (an encrypted field).
/// - **Extra data** — free-form `extra_data` fields (a separate tab, per the
///   rule in `AGENTS.md`).
///
/// `total_amount` is computed by the server and has no field here — it is never
/// sent.
class PointTypeFormScreen extends StatefulWidget {
  const PointTypeFormScreen({super.key, this.pointTypeId});

  final int? pointTypeId;

  @override
  State<PointTypeFormScreen> createState() => _PointTypeFormScreenState();
}

class _PointTypeFormScreenState extends State<PointTypeFormScreen> {
  final PointTypeCubit _cubit = Modular.get<PointTypeCubit>();
  final CustomFormsCubit _formsCubit = Modular.get<CustomFormsCubit>();

  /// The value ready to send (or `null` when the field was not filled in).
  LocalizedValue? _name;

  /// The initial name (for editing) — `EncryptedTextField` renders it itself.
  LocalizedValue? _initialName;

  /// Free-form `extra_data` fields with a unique id for stable keys.
  final List<_ExtraEntry> _extraFields = [];
  int _nextExtraId = 0;

  /// The chosen custom form — its fields are inserted from it.
  int? _selectedFormId;

  bool _saving = false;

  bool get _isEdit => widget.pointTypeId != null;

  @override
  void initState() {
    super.initState();
    final pointType = _findPointType();
    // Fill in the name and extra_data when editing an existing type.
    _initialName = pointType?.name;
    final extra = pointType?.extraData;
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
    // The keys are already loaded at app start (`App._initialise`), so they are
    // not pulled again here.
  }

  /// Finds the point type in the cubit state by id (the list is already
  /// loaded).
  PointType? _findPointType() {
    final id = widget.pointTypeId;
    if (id == null) return null;
    return _cubit.findById(id);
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

  /// The field changed: an encrypted value, "cleared" or "not touched".
  void _onNameChanged(EncryptedFieldValue value) {
    setState(() {
      _name = switch (value) {
        EncryptedValueChanged(:final value) => value,
        _ => null,
      };
    });
  }

  /// Inserts the chosen custom form's fields without overwriting the existing
  /// ones.
  void _applyForm(CustomForm form) {
    final existing = {for (final entry in _extraFields) entry.field.name};
    setState(() {
      _selectedFormId = form.id;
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
    final name = _name;
    if (name == null || name.value.trim().isEmpty) return;

    // Filled fields only — empty rows are not added to the map.
    final extraData = <String, dynamic>{
      for (final entry in _extraFields)
        if (entry.field.isFilled)
          entry.field.name.trim(): entry.field.jsonValue,
    };

    setState(() => _saving = true);
    final ok = await _cubit.save(
      id: widget.pointTypeId,
      name: name,
      extraData: extraData,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Modular.to.pop();
    } else {
      // The error text is the one the server returned (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'common.saveError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: AppPage(
          title: _isEdit
              ? 'rewards.editPointTypeTitle'.tr()
              : 'rewards.newPointTypeTitle'.tr(),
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

  /// The first tab — the name (an encrypted field).
  Widget _basicTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EncryptedTextField(
              label: 'common.name'.tr(),
              initialValue: _initialName,
              autofocus: !_isEdit,
              enabled: !_saving,
              onChanged: _onNameChanged,
            ),
            const SizedBox(height: 16),
            // `total_amount` is computed by the server — there is no field.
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
                final forms =
                    state is CustomFormsReady ? state.forms : const <CustomForm>[];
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
      initialValue: hasForms ? selectedId : null,
      isDense: true,
      decoration: InputDecoration(
        labelText: 'rewards.customFormLabel'.tr(),
        isDense: true,
      ),
      hint: Text(
        hasForms ? 'rewards.pickForm'.tr() : 'customForms.empty'.tr(),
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
