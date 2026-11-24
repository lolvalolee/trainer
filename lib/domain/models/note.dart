import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// The user's note from `GET /api/comment/`.
///
/// The server returns a paginated list. `text` is a `{value, keys}` object (it
/// can be encrypted, as with exercise and form names), `tags` a list of `{name}`
/// with plain strings (not encrypted).
class Note extends Equatable {
  /// The technical type name for the `content_type` directory (`Note`).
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
