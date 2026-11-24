import 'package:equatable/equatable.dart';

/// The object a comment is linked to (a training, an exercise and so on).
///
/// The comment creation screen can be opened **from different places** and for
/// different entities — so the minimum needed for linking is passed rather than
/// the object itself: [title] (to show "a comment on what"), [objectId] and
/// [contentTypeName] (to find `content_type_id` for `POST /api/comment/`).
class RelatedObject extends Equatable {
  const RelatedObject({
    required this.title,
    required this.objectId,
    required this.contentTypeName,
  });

  /// The human-readable label of the target ("Training 5", an exercise's name
  /// and so on).
  final String title;

  /// The `id` of the target object (in a comment — `object_id`).
  final int objectId;

  /// The technical type name (`UserTraining`, `UserExercise`...). It is used to
  /// find `content_type_id` in the `/api/content-type/` list.
  final String contentTypeName;

  @override
  List<Object?> get props => [title, objectId, contentTypeName];
}
