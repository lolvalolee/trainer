import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// Вправа користувача з `GET /api/user-exercise/`.
///
/// Сервер віддає пагінований список. `name` приходить обʼєктом (може бути
/// зашифрованим — див. [LocalizedValue]), а `extra_data` — або порожній, або
/// довільний обʼєкт із непередбачуваними ключами. Тому `extra_data` зберігаємо
/// як сирий `Map`, а не нав'язуємо структуру.
class UserExercise extends Equatable {
  const UserExercise({
    required this.id,
    required this.name,
    this.extraData,
  });

  factory UserExercise.fromJson(Map<String, dynamic> json) => UserExercise(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: LocalizedValue.fromJson(json['name']),
        // Через [asMap]: на web мапа приходить як ImmutableMap і пряме
        // приведення `as Map<String, dynamic>?` падає.
        extraData: asMap(json['extra_data']),
      );

  final int id;
  final LocalizedValue name;
  final Map<String, dynamic>? extraData;

  @override
  List<Object?> get props => [id, name, extraData];
}

