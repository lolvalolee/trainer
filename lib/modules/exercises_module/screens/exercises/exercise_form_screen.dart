import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/custom_form.dart';
import '../../../../domain/models/extra_field.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/user_exercise.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/extra_field_row.dart';
import '../../../custom_form_module/cubits/custom_forms/custom_forms_cubit.dart';
import '../../cubits/exercises/exercises_cubit.dart';

/// Форма вправи — окремий екран, спільний для створення й редагування.
///
/// Зберігає сама: по «Зберегти» кличе кубіт, при успіху закривається, при
/// помилці лишається й показує текст. [exerciseId] порожній — створення,
/// інакше — редагування (вправу беремо зі стану кубіта за id).
class ExerciseFormScreen extends StatefulWidget {
  const ExerciseFormScreen({super.key, this.exerciseId});

  final int? exerciseId;

  @override
  State<ExerciseFormScreen> createState() => _ExerciseFormScreenState();
}

class _ExerciseFormScreenState extends State<ExerciseFormScreen> {
  final ExercisesCubit _cubit = Modular.get<ExercisesCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final CustomFormsCubit _formsCubit = Modular.get<CustomFormsCubit>();

  /// Что поле отправит в `name`: не трогали / очистили / поменяли.
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  /// Начальное значение для [EncryptedTextField] (режим редактирования).
  LocalizedValue? _initialName;

  /// Довільні поля `extra_data` з унікальним id для стабільних ключів.
  final List<_ExtraEntry> _extraFields = [];
  int _nextExtraId = 0;

  /// Вибрана произвольная форма — з неї підставляємо поля.
  int? _selectedFormId;

  bool _saving = false;

  bool get _isEdit => widget.exerciseId != null;

  @override
  void initState() {
    super.initState();
    final exercise = _findExercise();
    _initialName = exercise?.name;
    // Заповнюємо extra_data, якщо редагуємо наявну вправу.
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
    // Форми потрібні для вибору у табі extra_data. Вантажимо самі, якщо
    // даних ще немає — не сподіваємось на попередні екрани.
    if (_formsCubit.state is! CustomFormsReady) _formsCubit.load();
  }

  /// Дістає вправу зі стану кубіта за id (список уже завантажено).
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

  /// Орієнтовний тип значення з `extra_data` (для відображення в редакторі).
  ExtraFieldType _inferType(Object? value) {
    if (value is int) return ExtraFieldType.integer;
    if (value is DateTime) return ExtraFieldType.datetime;
    if (value is String && DateTime.tryParse(value) != null) {
      return ExtraFieldType.datetime;
    }
    return ExtraFieldType.string;
  }

  /// Додає поля вибраної форми у `extra_data`.
  ///
  /// Беремо `name` і `data_type` з визначень форми, `field_label` — як підпис.
  /// Поля, чиє імʼя вже є, не чіпаємо; решту додаємо в кінець списку.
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

    // Лише заповнені поля — порожні рядки у словник не додаємо.
    final extraData = <String, dynamic>{
      for (final entry in _extraFields)
        if (entry.field.isFilled)
          entry.field.name.trim(): entry.field.jsonValue,
    };

    final name = _name;

    // Создание: пустое имя — сохранять нечего.
    if (!_isEdit && name is! EncryptedValueChanged) return;

    // Правка, но имя не меняли — отправляем прежнее как есть (`PUT` — полная
    // замена, без `name` сервер его обнулит).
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
            keepName: name is EncryptedValueUnchanged
                ? _initialName?.toJson()
                : null,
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
              // Кнопка збереження — спільна, внизу, поза табами.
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
        ),
      );

  /// Перший таб — усе, крім `extra_data`: назва та вибір ключів.
  Widget _basicTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Шифроване поле + вибір ключів — разом, як один блок.
            // Правка без пароля ключа → поле недоступне, текст не затирається.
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

  /// Другий таб — довільні дані `extra_data`.
  Widget _extraTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Селектор стежить за станом кубіта: форми вантажаться в initState
            // цього екрана, тож щойно прийдуть — список одразу зʼявиться.
            BlocBuilder<CustomFormsCubit, CustomFormsState>(
              bloc: _formsCubit,
              builder: (context, state) {
                final forms =
                    state is CustomFormsReady ? state.forms : const <CustomForm>[];
                return _FormPicker(
                  forms: forms,
                  selectedId: _selectedFormId,
                  onSelected: _applyForm,
                  passwordFor: _keyVault.passwordFor,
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

/// Вибір произвольной форми — першим полем таба «Додаткові дані».
///
/// Показує розшифровані назви форм; вибір застосовує батько ([onSelected]).
/// Показується **завжди** (одразу при переході на таб); якщо форм немає —
/// лишається недоступним із підказкою.
class _FormPicker extends StatelessWidget {
  const _FormPicker({
    required this.forms,
    required this.selectedId,
    required this.onSelected,
    required this.passwordFor,
  });

  final List<CustomForm> forms;
  final int? selectedId;
  final ValueChanged<CustomForm> onSelected;
  final String? Function(String name) passwordFor;

  @override
  Widget build(BuildContext context) {
    final hasForms = forms.isNotEmpty;

    return DropdownButtonFormField<int>(
      // Значення — id форми; ключ показуємо розшифрованим.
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
            child: Text(
              form.name.deciphered(passwordFor).isEmpty
                  ? 'common.noName'.tr()
                  : form.name.deciphered(passwordFor),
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

/// Рядок `extra_data` з унікальним id для стабільного ключа у списку.
class _ExtraEntry {
  const _ExtraEntry(this.uid, this.field);

  final int uid;
  final ExtraField field;

  _ExtraEntry copyWith({ExtraField? field}) =>
      _ExtraEntry(uid, field ?? this.field);
}

/// Редактор довільних даних `extra_data`.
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
