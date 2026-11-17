import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'event.dart';
import 'habit.dart';
import 'message.dart';
import 'note.dart';
import 'point_type.dart';
import 'regular_event.dart';
import 'reward.dart';
import 'training.dart';
import 'user_status.dart';

/// Запис «показ на головній» з `GET /api/main-page-display/`.
///
/// Сервер віддає пагінований список. Кожен запис посилається на довільний
/// обʼєкт через `content_type_id` + `content_object`; тип названо рядком у
/// `content_object_verbose_name` (`"UserTraining"`, `"Reward"` тощо).
///
/// Для кожного підтриманого типу є свій `to<Model>()`: картки на головній
/// різні, тож розбір і показ тримаємо окремо по типу. Новий тип = новий
/// `to<Model>()` тут, нова гілка в `_itemsView` і нова картка на екрані.
/// Запис непідтриманого типу всі методи повернуть `null` — його пропускаємо.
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

  /// Событие, якщо тип запису — `Event`; інакше `null`.
  Event? toEvent() {
    final data = contentObject;
    if (data == null || verboseName != Event.verboseName) return null;
    return Event.fromJson(data);
  }

  /// Регулярное событие, якщо тип запису — `RegularEvent`; інакше `null`.
  RegularEvent? toRegularEvent() {
    final data = contentObject;
    if (data == null || verboseName != RegularEvent.verboseName) return null;
    return RegularEvent.fromJson(data);
  }

  /// Привычка, якщо тип запису — `UserHabit`; інакше `null`.
  Habit? toHabit() {
    final data = contentObject;
    if (data == null || verboseName != Habit.verboseName) return null;
    return Habit.fromJson(data);
  }

  /// Награда, якщо тип запису — `Reward`; інакше `null`.
  Reward? toReward() {
    final data = contentObject;
    if (data == null || verboseName != Reward.verboseName) return null;
    return Reward.fromJson(data);
  }

  /// Статус користувача, якщо тип запису — `User status`; інакше `null`.
  UserStatus? toUserStatus() {
    final data = contentObject;
    if (data == null || verboseName != UserStatus.verboseName) return null;
    return UserStatus.fromJson(data);
  }

  /// Записка, якщо тип запису — `Note`; інакше `null`.
  Note? toNote() {
    final data = contentObject;
    if (data == null || verboseName != Note.verboseName) return null;
    return Note.fromJson(data);
  }

  /// Повідомлення, якщо тип запису — `Message`; інакше `null`.
  Message? toMessage() {
    final data = contentObject;
    if (data == null || verboseName != Message.verboseName) return null;
    return Message.fromJson(data);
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
