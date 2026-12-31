import 'package:equatable/equatable.dart';

import '../../utils/json.dart';

/// The user's private settings from `GET /api/private-settings/`.
///
/// There is exactly one record per user and it can only be edited (no creating
/// or deleting). `handler_repo` is a plain string (not encrypted): the path of a
/// git repository in the `owner/name` format.
///
/// `frontend_fork` is a plain string: the address of a frontend fork
/// repository (same shape as `handler_repo`), `null` when not set.
///
/// `notification_transport` is the list of chosen notification transport ids
/// (from `GET /api/notification-transport/`). The server may send them as a
/// list of ids or as a list of `{id, name}` objects — both are read as ids.
class PrivateSettings extends Equatable {
  const PrivateSettings({
    this.handlerRepo = '',
    this.frontendFork,
    this.notificationTransport = const [],
  });

  factory PrivateSettings.fromJson(Map<String, dynamic> json) =>
      PrivateSettings(
        handlerRepo: json['handler_repo'] as String? ?? '',
        frontendFork: json['frontend_fork'] as String?,
        notificationTransport: _transportIds(json['notification_transport']),
      );

  final String handlerRepo;

  /// The frontend fork address, or `null` when not set.
  final String? frontendFork;

  /// The chosen notification transport ids.
  final List<int> notificationTransport;

  /// Reads the transport ids from either `[1, 2]` or `[{"id": 1}, ...]`.
  static List<int> _transportIds(Object? value) {
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is num)
          item.toInt()
        else if (asMap(item)?['id'] case final id?)
          if (id is num) id.toInt(),
    ];
  }

  @override
  List<Object?> get props => [handlerRepo, frontendFork, notificationTransport];
}
