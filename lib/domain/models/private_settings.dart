import 'package:equatable/equatable.dart';

/// The user's private settings from `GET /api/private-settings/`.
///
/// There is exactly one record per user and it can only be edited (no creating
/// or deleting). `handler_repo` is a plain string (not encrypted): the path of a
/// git repository in the `owner/name` format.
class PrivateSettings extends Equatable {
  const PrivateSettings({this.handlerRepo = ''});

  factory PrivateSettings.fromJson(Map<String, dynamic> json) =>
      PrivateSettings(
        handlerRepo: json['handler_repo'] as String? ?? '',
      );

  final String handlerRepo;

  @override
  List<Object?> get props => [handlerRepo];
}
