import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../domain/models/custom_form.dart';
import '../../domain/models/extra_field.dart';

/// The row of one custom form field definition.
///
/// Three elements in one row: the machine name, the label and the type. Reused
/// on the form creation screen.
class CustomFormItemRow extends StatelessWidget {
  const CustomFormItemRow({
    super.key,
    required this.item,
    required this.onChanged,
    required this.onRemove,
  });

  final CustomFormItem item;
  final ValueChanged<CustomFormItem> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: TextFormField(
              initialValue: item.name,
              decoration: InputDecoration(
                labelText: 'customForms.itemName'.tr(),
                isDense: true,
              ),
              onChanged: (v) => onChanged(item.copyWith(name: v)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: TextFormField(
              initialValue: item.fieldLabel,
              decoration: InputDecoration(
                labelText: 'customForms.itemLabel'.tr(),
                isDense: true,
              ),
              onChanged: (v) => onChanged(item.copyWith(fieldLabel: v)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: DropdownButtonFormField<ExtraFieldType>(
              initialValue: item.type,
              isDense: true,
              decoration: InputDecoration(
                labelText: 'customForms.itemType'.tr(),
                isDense: true,
              ),
              items: [
                for (final type in ExtraFieldType.values)
                  DropdownMenuItem(value: type, child: Text(type.wire)),
              ],
              onChanged: (type) {
                if (type == null) return;
                onChanged(item.copyWith(type: type));
              },
            ),
          ),
          IconButton(
            icon: const Icon(Icons.remove_circle_outline),
            color: Theme.of(context).colorScheme.error,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }
}
