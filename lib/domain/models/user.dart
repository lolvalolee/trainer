import 'package:equatable/equatable.dart';

/// Профіль користувача, який повертає бекенд (`GET /api/profile/`).
///
/// Обовʼязковий лише `id`; решта полів може прийти як `null`, тому всі вони
/// nullable. Це чесніше відображає контракт сервера, ніж підстановка '' —
/// виклик завжди може відрізнити «порожньо» від «відсутнє».
class User extends Equatable {
  const User({
    required this.id,
    this.firstName,
    this.lastName,
    this.telegramNickname,
    this.telegramStatus,
    this.timezone,
    this.language,
    this.image,
  });

  /// Розбір з JSON. `image` приходить відносним шляхом (`/media/...`) — його
  /// повний URL збирається там, де відома базова адреса сервера.
  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num).toInt(),
        firstName: json['first_name'] as String?,
        lastName: json['last_name'] as String?,
        telegramNickname: json['telegram_nickname'] as String?,
        telegramStatus: json['telegram_status'] as String?,
        timezone: json['timezone'] as String?,
        language: json['language'] as String?,
        image: json['image'] as String?,
      );

  final int id;
  final String? firstName;
  final String? lastName;
  final String? telegramNickname;
  final String? telegramStatus;
  final String? timezone;
  final String? language;
  final String? image;

  /// Імʼя для показу. Якщо імені немає — підставляємо нік із телеграма, щоб в
  /// інтерфейсі ніколи не було пустого рядка.
  String get displayName {
    final full = '${firstName ?? ''} ${lastName ?? ''}'.trim();
    if (full.isNotEmpty) return full;
    final nick = telegramNickname?.trim() ?? '';
    if (nick.isNotEmpty) return nick;
    return 'Користувач';
  }

  @override
  List<Object?> get props => [
        id,
        firstName,
        lastName,
        telegramNickname,
        telegramStatus,
        timezone,
        language,
        image,
      ];
}

