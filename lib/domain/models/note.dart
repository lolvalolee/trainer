import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// Записка користувача з `GET /api/comment/`.
///
/// Сервер віддає пагінований список. `text` — обʼєкт `{value, keys}` (може бути
/// зашифрованим, як назви вправ/форм), `tags` — список `{name}` звичайними
/// рядками (не шифруються).
class Note extends Equatable {
  /// Технічна назва типу для довідника `content_type` (`Note`).
  static const String verboseName = 'Note';

  const Note({
    required this.id,
    this.text = const LocalizedValue(),
    this.tags = const [],
    this.created,
  });

  factory Note.fromJson(Map<String, dynamic> json) => Note(
        id: (json['id'] as num).toInt(),
        text: LocalizedValue.fromJson(json['text']),
        tags: asMapList(json['tags'])
            .map((tag) => tag['name'] as String? ?? '')
            .where((name) => name.isNotEmpty)
            .toList(),
        created: json['created'] as String?,
      );

  final int id;
  final LocalizedValue text;
  final List<String> tags;
  final String? created;

  @override
  List<Object?> get props => [id, text, tags, created];
}
