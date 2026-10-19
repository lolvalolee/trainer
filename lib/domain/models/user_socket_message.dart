import 'dart:convert';

/// Розібране повідомлення з WebSocket-каналу користувача.
///
/// Сервер шле події на кшталт:
/// ```json
/// {
///   "type": "items.changed",
///   "data": [ { ...змінені або додані обʼєкти... } ],
///   "action": "items-change",
///   "object_type": "RegularEvent",
///   "action_type": "regular-event"
/// }
/// ```
///
/// Нас цікавить лише `action == "items-change"`: «частину обʼєктів типу
/// [objectType] змінено або додано, ось їхні нові дані». Решта `action`
/// (службові кадри, пінги) поки не обробляється.
class UserSocketMessage {
  const UserSocketMessage({
    required this.action,
    required this.objectType,
    required this.actionType,
    required this.data,
  });

  /// Значення `action`, яке ми обробляємо.
  static const String itemsChangeAction = 'items-change';

  /// Розбирає сире повідомлення каналу. `null`, якщо кадр некоректний або це
  /// не `items-change` — такі просто пропускаємо.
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

  /// Django-`verbose_name` моделі (напр. `"RegularEvent"`). За ним вирішуємо,
  /// який кубіт має оновити свій список.
  final String objectType;

  /// Машинний ідентифікатор дії (напр. `"regular-event"`).
  final String actionType;

  /// Лише **змінені або додані** обʼєкти ([objectType]). Не згадані в списку
  /// обʼєкти чіпати не можна — про них змін не було.
  final List<dynamic> data;
}
