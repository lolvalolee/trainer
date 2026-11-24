import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'extra_field.dart';
import 'localized_value.dart';

/// One field definition inside a [CustomForm].
///
/// `name` is the machine name of the field, `field_label` the label shown to the
/// user, `data_type` the value type (`string`/`int`/`datetime`). `data_type` is
/// translated into [ExtraFieldType] to reuse the type that already exists.
class CustomFormItem extends Equatable {
  const CustomFormItem({
    this.id,
    this.name = '',
    this.fieldLabel = '',
    this.type = ExtraFieldType.string,
  });

  factory CustomFormItem.fromJson(Map<String, dynamic> json) => CustomFormItem(
        id: (json['id'] as num?)?.toInt(),
        name: json['name'] as String? ?? '',
        fieldLabel: json['field_label'] as String? ?? '',
        type: ExtraFieldType.fromWire(json['data_type'] as String? ?? ''),
      );

  final int? id;
  final String name;
  final String fieldLabel;
  final ExtraFieldType type;

  CustomFormItem copyWith({
    int? id,
    String? name,
    String? fieldLabel,
    ExtraFieldType? type,
  }) =>
      CustomFormItem(
        id: id ?? this.id,
        name: name ?? this.name,
        fieldLabel: fieldLabel ?? this.fieldLabel,
        type: type ?? this.type,
      );

  /// The record for the server. `id` is added only when present (on creation
  /// there is none).
  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': name,
        'field_label': fieldLabel,
        'data_type': type.wire,
      };

  @override
  List<Object?> get props => [id, name, fieldLabel, type];
}

/// A user's custom form from `GET /api/custom-form/`.
///
/// `name` is a `{value, keys}` object (it can be encrypted, as with exercises),
/// `custom_form_items` the list of the form's field definitions.
class CustomForm extends Equatable {
  const CustomForm({
    required this.id,
    required this.name,
    this.items = const [],
  });

  factory CustomForm.fromJson(Map<String, dynamic> json) => CustomForm(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: LocalizedValue.fromJson(json['name']),
        items: asMapList(json['custom_form_items'])
            .map(CustomFormItem.fromJson)
            .toList(),
      );

  final int id;
  final LocalizedValue name;
  final List<CustomFormItem> items;

  @override
  List<Object?> get props => [id, name, items];
}
