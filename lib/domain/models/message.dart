import 'package:equatable/equatable.dart';

import '../../utils/json.dart';

/// Сообщение из `GET /api/message/`.
///
/// Сервер отдаёт пагинований список. Як саме показати повідомлення — залежить
/// від [notificationType]; поки підтримуємо лише `notification_message`, для
/// якого беремо [title] із `extra_data.title`.
class Message extends Equatable {
  const Message({
    required this.id,
    required this.notificationType,
    this.title = '',
    this.created,
  });

  factory Message.fromJson(Map<String, dynamic> json) => Message(
        id: (json['id'] as num).toInt(),
        notificationType: json['notification_type'] as String? ?? '',
        title: asMap(json['extra_data'])?['title'] as String? ?? '',
        created: json['created'] as String?,
      );

  /// Тип повідомлення. Визначає, як його показувати (див. [title]).
  static const String typeNotificationMessage = 'notification_message';

  final int id;
  final String notificationType;

  /// Заголовок для типу `notification_message` (з `extra_data.title`).
  final String title;

  final String? created;

  @override
  List<Object?> get props => [id, notificationType, title, created];
}
