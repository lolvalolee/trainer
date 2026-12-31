import 'package:equatable/equatable.dart';

/// The user profile the backend returns (`GET /api/profile/`).
///
/// Only `id` is required; the other fields may come as `null`, hence they are
/// all nullable. That reflects the server contract more honestly than
/// substituting '' — the caller can always tell "empty" from "missing".
class User extends Equatable {
  const User({
    required this.id,
    this.firstName,
    this.lastName,
    this.telegramNickname,
    this.nickname,
    this.telegramStatus,
    this.timezone,
    this.language,
    this.image,
  });

  /// Parsing from JSON. `image` arrives as a relative path (`/media/...`) — its
  /// full URL is assembled where the server base address is known.
  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num).toInt(),
        firstName: json['first_name'] as String?,
        lastName: json['last_name'] as String?,
        telegramNickname: json['telegram_nickname'] as String?,
        nickname: json['nickname'] as String?,
        telegramStatus: json['telegram_status'] as String?,
        timezone: json['timezone'] as String?,
        language: json['language'] as String?,
        image: json['image'] as String?,
      );

  final int id;
  final String? firstName;
  final String? lastName;
  final String? telegramNickname;

  /// The user's login name on the server: latin letters, digits, `-` and `_`.
  /// Used in the fork subdomain (`~<nickname>.<host>`).
  final String? nickname;
  final String? telegramStatus;
  final String? timezone;
  final String? language;
  final String? image;

  /// The name to display. Without a first name and a nick — an empty string:
  /// the localised placeholder is the UI's job, not the model's (the model has
  /// no `context`).
  String get displayName {
    final full = '${firstName ?? ''} ${lastName ?? ''}'.trim();
    if (full.isNotEmpty) return full;
    return telegramNickname?.trim() ?? '';
  }

  @override
  List<Object?> get props => [
        id,
        firstName,
        lastName,
        telegramNickname,
        nickname,
        telegramStatus,
        timezone,
        language,
        image,
      ];
}

