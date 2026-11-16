import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/custom_form.dart';
import '../../../../domain/models/extra_field.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/point_type.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../../widgets/app_core/extra_field_row.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../custom_form_module/cubits/custom_forms/custom_forms_cubit.dart';
import '../../cubits/point_type_cubit.dart';

/// Форма типу нагороди — окремий екран, спільний для створення й редагування.
///
/// Зберігає сама: по «Зберегти» кличе кубіт, при успіху закривається, при
/// помилці лишається й показує текст. [pointTypeId] порожній — створення,
/// інакше — редагування (тип беремо зі стану кубіта за id).
///
/// Два таби, як у формі вправи:
/// - **Основне** — назва (шифроване поле).
/// - **Додаткові дані** — довільні поля `extra_data` (окремий таб, за
///   правилом із `AGENTS.md`).
///
/// `total_amount` сервер обчислює сам і у формі його немає — не надсилаємо.
class PointTypeFormScreen extends StatefulWidget {
  const PointTypeFormScreen({super.key, this.pointTypeId});

  final int? pointTypeId;

  @override
  State<PointTypeFormScreen> createState() => _PointTypeFormScreenState();
}

class _PointTypeFormScreenState extends State<PointTypeFormScreen> {
  final PointTypeCubit _cubit = Modular.get<PointTypeCubit>();
  final CustomFormsCubit _formsCubit = Modular.get<CustomFormsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  /// Готове до відправки значення (або `null`, якщо поле не заповнили).
  LocalizedValue? _name;

  /// Початкова назва (для редагування) — `EncryptedTextField` показує її сам.
  LocalizedValue? _initialName;

  /// Довільні поля `extra_data` з унікальним id для стабільних ключів.
  final List<_ExtraEntry> _extraFields = [];
  int _nextExtraId = 0;

  /// Вибрана произвольная форма — з неї підставляємо поля.
  int? _selectedFormId;

  bool _saving = false;

  bool get _isEdit => widget.pointTypeId != null;

  @override
  void initState() {
    super.initState();
    final pointType = _findPointType();
    // Заповнюємо назву й extra_data, якщо редагуємо наявний тип.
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
    // Форми потрібні для вибору на табі extra_data. Вантажимо самі, якщо
    // даних ще немає — не сподіваємось на попередні екрани.
    if (_formsCubit.state is! CustomFormsReady) _formsCubit.load();
    // Ключі — заздалегідь: інакше перше введення в `EncryptedTextField`
    // відбувається, поки їхній список ще порожній, і `onChanged` не спрацьовує.
    _keysCubit.load();
  }

  /// Дістає тип нагороди зі стану кубіта за id (список уже завантажено).
  PointType? _findPointType() {
    final id = widget.pointTypeId;
    if (id == null) return null;
    return _cubit.findById(id);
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

  /// Поле змінилось: шифроване значення, «очищено» або «не трогали».
  void _onNameChanged(EncryptedFieldValue value) {
    setState(() {
      _name = switch (value) {
        EncryptedValueChanged(:final value) => value,
        _ => null,
      };
    });
  }

  /// Підставляє поля вибраної произвольной форми, не затираючи вже додані.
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

    // Лише заповнені поля — порожні рядки у словник не додаємо.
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
      // Текст помилки — той, що повернув сервер (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'Помилка збереження');
    }
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: AppPage(
          title: _isEdit ? 'Редагувати тип нагороди' : 'Новий тип нагороди',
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

  /// Перший таб — назва (шифроване поле).
  Widget _basicTab() => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EncryptedTextField(
              label: 'Назва',
              initialValue: _initialName,
              autofocus: !_isEdit,
              enabled: !_saving,
              onChanged: _onNameChanged,
            ),
            const SizedBox(height: 16),
            // `total_amount` обчислює сервер — у формі його немає.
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
      initialValue: hasForms ? selectedId : null,
      isDense: true,
      decoration: const InputDecoration(
        labelText: 'Довільна форма',
        isDense: true,
      ),
      hint: Text(
        hasForms ? 'Виберіть форму' : 'Форм поки немає',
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
