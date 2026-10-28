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
    this.reportDate,
    this.created,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    final extra = asMap(json['extra_data']);
    return Message(
      id: (json['id'] as num).toInt(),
      notificationType: json['notification_type'] as String? ?? '',
      title: extra?['title'] as String? ?? '',
      reportDate: extra?['report_date'] as String?,
      created: json['created'] as String?,
    );
  }

  /// Тип повідомлення. Визначає, як його показувати (див. [title]).
  static const String typeNotificationMessage = 'notification_message';

  /// Запит відзвітувати про виконання привычки (4 варіанти відповіді).
  static const String typeHabitAskAccomplish =
      'notification_habit_ask_cooomplish';

  final int id;
  final String notificationType;

  /// Заголовок для типу `notification_message` (з `extra_data.title`).
  final String title;

  /// Дата звіту про привычку (`extra_data.report_date`, напр. `2026-10-25`).
  final String? reportDate;

  final String? created;

  @override
  List<Object?> get props => [id, notificationType, title, reportDate, created];
}
