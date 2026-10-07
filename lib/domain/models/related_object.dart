import 'package:equatable/equatable.dart';

/// Обʼєкт, до якого привʼязуємо коментар (тренування, вправа тощо).
///
/// Екран створення коментаря може відкриватись **з різних місць** і для різних
/// сутностей — тож передаємо не сам обʼєкт, а мінімум для привʼязки:
/// [title] (щоб показати «на що коментар»), [objectId] і [contentTypeName]
/// (щоб знайти `content_type_id` для `POST /api/comment/`).
class RelatedObject extends Equatable {
  const RelatedObject({
    required this.title,
    required this.objectId,
    required this.contentTypeName,
  });

  /// Людино-читний підпис цілі («Тренування 5», назва вправи тощо).
  final String title;

  /// `id` цільового обʼєкта (у коментарі — `object_id`).
  final int objectId;

  /// Технічна назва типу (`UserTraining`, `UserExercise`...). За нею шукаємо
  /// `content_type_id` у списку `/api/content-type/`.
  final String contentTypeName;

  @override
  List<Object?> get props => [title, objectId, contentTypeName];
}
