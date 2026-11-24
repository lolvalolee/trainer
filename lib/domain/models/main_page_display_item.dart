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

/// A "show on the main page" entry from `GET /api/main-page-display/`.
///
/// The server returns a paginated list. Each entry points to an arbitrary object
/// through `content_type_id` + `content_object`; the type is named as a string
/// in `content_object_verbose_name` (`"UserTraining"`, `"Reward"` and so on).
///
/// Every supported type has its own `to<Model>()`: the cards on the main page
/// differ, so parsing and rendering are kept per type. A new type means a new
/// `to<Model>()` here, a new branch in `_itemsView` and a new card on the
/// screen. For an unsupported type every method returns `null` — such an entry
/// is skipped.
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

  /// The technical type name, e.g. `UserTraining` (cf. [Training.verboseName]).
  final String verboseName;

  /// The object itself — a raw map, parsed depending on [verboseName].
  final Map<String, dynamic>? contentObject;

  /// The training, when the entry type is `UserTraining`; otherwise `null`.
  ///
  /// Such entries are not shown yet (no other types are supported).
  Training? toTraining() {
    final data = contentObject;
    if (data == null || verboseName != Training.verboseName) return null;
    return Training.fromJson(data);
  }

  /// The reward type, when the entry type is `PointType`; otherwise `null`.
  PointType? toPointType() {
    final data = contentObject;
    if (data == null || verboseName != PointType.verboseName) return null;
    return PointType.fromJson(data);
  }

  /// The event, when the entry type is `Event`; otherwise `null`.
  Event? toEvent() {
    final data = contentObject;
    if (data == null || verboseName != Event.verboseName) return null;
    return Event.fromJson(data);
  }

  /// The regular event, when the entry type is `RegularEvent`; otherwise
  /// `null`.
  RegularEvent? toRegularEvent() {
    final data = contentObject;
    if (data == null || verboseName != RegularEvent.verboseName) return null;
    return RegularEvent.fromJson(data);
  }

  /// The habit, when the entry type is `UserHabit`; otherwise `null`.
  Habit? toHabit() {
    final data = contentObject;
    if (data == null || verboseName != Habit.verboseName) return null;
    return Habit.fromJson(data);
  }

  /// The reward, when the entry type is `Reward`; otherwise `null`.
  Reward? toReward() {
    final data = contentObject;
    if (data == null || verboseName != Reward.verboseName) return null;
    return Reward.fromJson(data);
  }

  /// The user status, when the entry type is `User status`; otherwise `null`.
  UserStatus? toUserStatus() {
    final data = contentObject;
    if (data == null || verboseName != UserStatus.verboseName) return null;
    return UserStatus.fromJson(data);
  }

  /// The note, when the entry type is `Note`; otherwise `null`.
  Note? toNote() {
    final data = contentObject;
    if (data == null || verboseName != Note.verboseName) return null;
    return Note.fromJson(data);
  }

  /// The message, when the entry type is `Message`; otherwise `null`.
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
