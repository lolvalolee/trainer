import 'package:equatable/equatable.dart';

import '../../utils/json.dart';

/// A question from `extra_data.questions` of a message of type
/// `notification_question`.
///
/// A button: [title] is the label, `action` is what happens on tap. The shape
/// of `action` is set by the backend; only what is needed to call a script is
/// parsed.
class MessageQuestion extends Equatable {
  const MessageQuestion({required this.title, this.actionType = '', this.handlerName = '', this.handlerExtraData = const {}});

  factory MessageQuestion.fromJson(Map<String, dynamic> json) {
    final action = asMap(json['action']);
    return MessageQuestion(
      title: json['title'] as String? ?? '',
      actionType: action?['type'] as String? ?? '',
      handlerName: asMap(action?['qs'])?['name'] as String? ?? '',
      handlerExtraData: asMap(action?['handler_extra_data']) ?? const {},
    );
  }

  /// The button label.
  final String title;

  /// The action type (`call_handler` calls the [handlerName] script).
  final String actionType;

  /// The handler script name from `action.qs.name`.
  final String handlerName;

  /// The values the backend passes to the script as `handler_extra_data`.
  final Map<String, dynamic> handlerExtraData;

  /// A tap calls the handler script.
  bool get callsHandler => actionType == Message.actionCallHandler;

  @override
  List<Object?> get props =>
      [title, actionType, handlerName, handlerExtraData];
}

/// A message from `GET /api/message/`.
///
/// The server returns a paginated list. How a message is rendered depends on
/// [notificationType]:
/// - `notification_message` — plain text from `extra_data.title`;
/// - `notification_question` — a question with buttons (`extra_data.questions`);
/// - `notification_habit_ask_complish` — a habit report request.
class Message extends Equatable {
  const Message({
    required this.id,
    required this.notificationType,
    this.title = '',
    this.questions = const [],
    this.reportDate,
    this.transport = '',
    this.isRead = false,
    this.created,
    this.raw = const {},
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    final extra = asMap(json['extra_data']);
    return Message(
      id: (json['id'] as num).toInt(),
      notificationType: json['notification_type'] as String? ?? '',
      title: extra?['title'] as String? ?? '',
      questions: [
        for (final question in asMapList(extra?['questions']))
          MessageQuestion.fromJson(question),
      ],
      reportDate: extra?['report_date'] as String?,
      transport: json['transport'] as String? ?? '',
      isRead: json['is_read'] as bool? ?? false,
      created: json['created'] as String?,
      // The original JSON — shown for unknown types.
      raw: json,
    );
  }

  /// The model's Django `verbose_name`. The server puts it into WebSocket
  /// messages as `object_type`, so it tells which cubit must update its list.
  static const String verboseName = 'Message';

  /// The desktop transport channel name — only such messages are shown.
  static const String transportDesktop = 'desktop';

  /// The message type. It decides how the message is rendered (see the class
  /// doc).
  static const String typeNotificationMessage = 'notification_message';

  /// A request to report a habit (4 answer options).
  static const String typeHabitAskAccomplish =
      'notification_habit_ask_complish';

  /// A question with buttons: `extra_data.questions`.
  static const String typeNotificationQuestion = 'notification_question';

  /// `action.type`: a tap calls the handler script.
  static const String actionCallHandler = 'call_handler';

  final int id;
  final String notificationType;

  /// The title for `notification_message` (from `extra_data.title`).
  final String title;

  /// The buttons for `notification_question` (from `extra_data.questions`).
  final List<MessageQuestion> questions;

  /// The habit report date (`extra_data.report_date`, e.g. `2026-10-25`).
  final String? reportDate;

  /// The transport channel (e.g. `desktop`). WebSocket changes are filtered by
  /// it.
  final String transport;

  /// Whether the message is already read. Unread ones are listed; read ones
  /// (e.g. arriving over the WebSocket) are not added.
  final bool isRead;

  final String? created;

  /// The message's original JSON from the server, kept untouched.
  ///
  /// Needed for diagnostics only: an unknown [notificationType] has no look of
  /// its own, so this JSON is shown in a dialog.
  final Map<String, dynamic> raw;

  @override
  List<Object?> get props =>
      [
        id,
        notificationType,
        title,
        questions,
        reportDate,
        transport,
        isRead,
        created,
        raw,
      ];
}
