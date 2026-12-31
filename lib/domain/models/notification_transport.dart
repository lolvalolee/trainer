import 'package:equatable/equatable.dart';

/// A notification transport from `GET /api/notification-transport/`.
///
/// The server returns a paginated list of `{ "id": ..., "name": ... }`
/// (`desktop`, `email`, `telegram`, ...). The name is a plain string, not a
/// `{value, keys}` object.
class NotificationTransport extends Equatable {
  const NotificationTransport({required this.id, required this.name});

  factory NotificationTransport.fromJson(Map<String, dynamic> json) =>
      NotificationTransport(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
      );

  final int id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}
