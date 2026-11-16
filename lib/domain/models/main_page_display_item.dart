import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'point_type.dart';
import 'training.dart';

/// Запис «показ на головній» з `GET /api/main-page-display/`.
///
/// Сервер віддає пагінований список. Кожен запис посилається на довільний
/// обʼєкт через `content_type_id` + `content_object`; тип названо рядком у
/// `content_object_verbose_name` (`"UserTraining"`, `"Reward"` тощо).
///
/// Підтримуємо тренування ([toTraining]) і типи нагород ([toPointType]);
/// запис іншого типу обидва методи повернуть як `null` — його пропускаємо.
class MainPageDisplayItem extends Equatable {
  const MainPageDisplayItem({
    required this.id,
    this.position,
    this.displayFrom,
    this.displayTo,
    this.objectId,
    this.contentTypeId,
    this.verboseName = '',
    this.contentObject,
  });

  factory MainPageDisplayItem.fromJson(Map<String, dynamic> json) =>
      MainPageDisplayItem(
        id: (json['id'] as num).toInt(),
        position: (json['position'] as num?)?.toInt(),
        displayFrom: json['display_from'] as String?,
        displayTo: json['display_to'] as String?,
        objectId: (json['object_id'] as num?)?.toInt(),
        contentTypeId: (json['content_type_id'] as num?)?.toInt(),
        verboseName: json['content_object_verbose_name'] as String? ?? '',
        contentObject: asMap(json['content_object']),
      );

  final int id;
  final int? position;
  final String? displayFrom;
  final String? displayTo;
  final int? objectId;
  final int? contentTypeId;

  /// Технічна назва типу, напр. `UserTraining` (пор. [Training.verboseName]).
  final String verboseName;

  /// Сам обʼєкт — сира мапа; розбираємо її залежно від [verboseName].
  final Map<String, dynamic>? contentObject;

  /// Тренування, якщо тип запису — `UserTraining`; інакше `null`.
  ///
  /// Такі записи ми поки що не показуємо (інші типи не підтримуємо).
  Training? toTraining() {
    final data = contentObject;
    if (data == null || verboseName != Training.verboseName) return null;
    return Training.fromJson(data);
  }

  /// Тип нагороди, якщо тип запису — `PointType`; інакше `null`.
  PointType? toPointType() {
    final data = contentObject;
    if (data == null || verboseName != PointType.verboseName) return null;
    return PointType.fromJson(data);
  }

  @override
  List<Object?> get props => [
        id,
        position,
        displayFrom,
        displayTo,
        objectId,
        contentTypeId,
        verboseName,
        contentObject,
      ];
}
