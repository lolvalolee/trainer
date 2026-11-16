import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/custom_form.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/custom_form_item_row.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../cubits/custom_forms/custom_forms_cubit.dart';

/// Екран створення произвольной форми.
///
/// Шифрування назви — вся логіка в [EncryptedTextField] (вибір ключів,
/// disabled без пароля, зашифроване значення). Форма лише збирає визначення
/// полів і шле в кубіт.
class CustomFormCreateScreen extends StatefulWidget {
  const CustomFormCreateScreen({super.key});

  @override
  State<CustomFormCreateScreen> createState() => _CustomFormCreateScreenState();
}

class _CustomFormCreateScreenState extends State<CustomFormCreateScreen> {
  final CustomFormsCubit _cubit = Modular.get<CustomFormsCubit>();

  /// Что поле отправит в `name`: не трогали / очистили / поменяли.
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  /// Поля форми з унікальним id для стабільних ключів у списку.
  final List<_ItemEntry> _items = [];
  int _nextItemId = 0;

  bool _saving = false;

  Future<void> _save() async {
    // Здесь только создание: «не трогали» = пусто, отправлять нечего.
    final name = _name;
    if (name is! EncryptedValueChanged || _saving) return;

    // Беручи лише заповнені визначення полів.
    final items = [
      for (final entry in _items)
        if (entry.item.name.trim().isNotEmpty) entry.item,
    ];

    setState(() => _saving = true);
    final ok = await _cubit.add(
      value: name.value.value,
      keys: name.value.keys ?? const [],
      items: items,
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
  Widget build(BuildContext context) => AppPage(
        title: 'customForms.createTitle'.tr(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Шифроване поле + вибір ключів — разом, як один блок.
              EncryptedTextField(
                label: 'customForms.name'.tr(),
                autofocus: true,
                enabled: !_saving,
                textInputAction: TextInputAction.done,
                onChanged: (v) => setState(() => _name = v),
              ),
              const SizedBox(height: 16),
              _ItemsEditor(
                entries: _items,
                onChanged: (index, item) => setState(
                  () => _items[index] = _items[index].copyWith(item: item),
                ),
                onAdd: () => setState(
                  () => _items.add(
                    _ItemEntry(_nextItemId++, const CustomFormItem()),
                  ),
                ),
                onRemove: (index) => setState(() => _items.removeAt(index)),
              ),
              const SizedBox(height: 24),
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
            ],
          ),
        ),
      );
}

/// Визначення поля з унікальним id для стабільного ключа у списку.
class _ItemEntry {
  const _ItemEntry(this.uid, this.item);

  final int uid;
  final CustomFormItem item;

  _ItemEntry copyWith({CustomFormItem? item}) =>
      _ItemEntry(uid, item ?? this.item);
}

/// Редактор визначень полів форми.
class _ItemsEditor extends StatelessWidget {
  const _ItemsEditor({
    required this.entries,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
  });

  final List<_ItemEntry> entries;
  final void Function(int index, CustomFormItem item) onChanged;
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
              'customForms.items'.tr(),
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
          CustomFormItemRow(
            key: ValueKey(entries[i].uid),
            item: entries[i].item,
            onChanged: (item) => onChanged(i, item),
            onRemove: () => onRemove(i),
          ),
      ],
    );
  }
}
