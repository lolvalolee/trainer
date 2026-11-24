import 'dart:convert';

/// A parsed message from the user's WebSocket channel.
///
/// The server sends events like this:
/// ```json
/// {
///   "type": "items.changed",
///   "data": [ { ...changed or added objects... } ],
///   "action": "items-change",
///   "object_type": "RegularEvent",
///   "action_type": "regular-event"
/// }
/// ```
///
/// Only `action == "items-change"` matters: "some objects of type [objectType]
/// were changed or added, here is their new data". The other `action` values
/// (service frames, pings) are not handled yet.
class UserSocketMessage {
  const UserSocketMessage({
    required this.action,
    required this.objectType,
    required this.actionType,
    required this.data,
  });

  /// The `action` value that is handled.
  static const String itemsChangeAction = 'items-change';

  /// Parses a raw channel message. `null` when the frame is malformed or is not
  /// `items-change` — such frames are simply skipped.
  static UserSocketMessage? tryParse(dynamic raw) {
    final Map<String, dynamic> json;
    try {
      if (raw is String) {
        final decoded = jsonDecode(raw);
        if (decoded is! Map) return null;
        json = decoded.cast<String, dynamic>();
      } else if (raw is Map) {
        json = raw.cast<String, dynamic>();
      } else {
        return null;
      }
    } catch (_) {
      return null;
    }

    final action = json['action'] as String? ?? '';
    if (action != itemsChangeAction) return null;

    return UserSocketMessage(
      action: action,
      objectType: json['object_type'] as String? ?? '',
      actionType: json['action_type'] as String? ?? '',
      data: switch (json['data']) {
        final List list => list,
        _ => const [],
      },
    );
  }

  final String action;

  /// The model's Django `verbose_name` (e.g. `"RegularEvent"`). It tells which
  /// cubit has to refresh its list.
  final String objectType;

  /// The machine identifier of the action (e.g. `"regular-event"`).
  final String actionType;

  /// **Changed or added** objects only ([objectType]). Objects not mentioned in
  /// the list must not be touched — nothing changed about them.
  final List<dynamic> data;
}
