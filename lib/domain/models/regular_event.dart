import 'package:equatable/equatable.dart';

import 'localized_value.dart';

/// Регулярне (повторюване) событие з `GET /api/regular-event/`.
///
/// Сервер віддає пагінований список. Нас тут цікавить лише `name` — це обʼєкт
/// `{value, keys}` (може бути зашифрованим, як [LocalizedValue]). При створенні
/// тренування вибране событие шлемо в `event.regular_event` його `id`.
class RegularEvent extends Equatable {
  const RegularEvent({required this.id, this.name = const LocalizedValue()});

  factory RegularEvent.fromJson(Map<String, dynamic> json) => RegularEvent(
        id: (json['id'] as num).toInt(),
        name: LocalizedValue.fromJson(json['name']),
      );

  final int id;
  final LocalizedValue name;

  @override
  List<Object?> get props => [id, name];
}
