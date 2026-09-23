import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'extra_field.dart';
import 'localized_value.dart';

/// Одне поле-визначення у складі [CustomForm].
///
/// `name` — машинне імʼя поля, `field_label` — підпис для користувача,
/// `data_type` — тип значення (`string`/`int`/`datetime`). `data_type`
/// перекладаємо у [ExtraFieldType], щоб переиспользовать уже наявний тип.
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

  /// Запис для сервера. `id` додаємо лише коли він є (при створенні — немає).
  Map<String, dynamic> toJson() => {
        if (id != null) 'id': id,
        'name': name,
        'field_label': fieldLabel,
        'data_type': type.wire,
      };

  @override
  List<Object?> get props => [id, name, fieldLabel, type];
}

/// Произвольная форма користувача з `GET /api/custom-form/`.
///
/// `name` — обʼєкт `{value, keys}` (може бути зашифрованим, як у вправ),
/// `custom_form_items` — перелік визначень полів форми.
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
