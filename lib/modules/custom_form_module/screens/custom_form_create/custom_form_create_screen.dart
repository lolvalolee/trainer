import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/custom_form.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/custom_form_item_row.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../cubits/custom_forms/custom_forms_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The custom form creation screen.
///
/// Encryption of the name — the whole logic lives in [EncryptedTextField] (key
/// selection, disabled without a password, the encrypted value). The form only
/// collects the field definitions and sends them to the cubit.
class CustomFormCreateScreen extends StatefulWidget {
  const CustomFormCreateScreen({super.key});

  @override
  State<CustomFormCreateScreen> createState() => _CustomFormCreateScreenState();
}

class _CustomFormCreateScreenState extends State<CustomFormCreateScreen> {
  final CustomFormsCubit _cubit = Modular.get<CustomFormsCubit>();

  /// What the field will send as `name`: untouched / cleared / changed.
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  /// The form fields, each with a unique id for stable keys in the list.
  final List<_ItemEntry> _items = [];
  int _nextItemId = 0;

  bool _saving = false;

  Future<void> _save() async {
    // Creation only: "untouched" means empty, there is nothing to send.
    final name = _name;
    if (name is! EncryptedValueChanged || _saving) return;

    // Only the filled-in field definitions are taken.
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
              // The encrypted field + key selection — together, as one block.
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
              SubmitButton(
                label: 'common.save'.tr(),
                saving: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      );
}

/// A field definition with a unique id for a stable key in the list.
class _ItemEntry {
  const _ItemEntry(this.uid, this.item);

  final int uid;
  final CustomFormItem item;

  _ItemEntry copyWith({CustomFormItem? item}) =>
      _ItemEntry(uid, item ?? this.item);
}

/// The editor of the form's field definitions.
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
