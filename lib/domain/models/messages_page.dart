import 'package:equatable/equatable.dart';

import 'message.dart';

/// Сторінка повідомлень: сам список і загальна кількість із пагінації.
///
/// `count` приходить в одному відповіді зі `results` — тож беремо його одразу,
/// без окремого запиту. Панель використовує `count` для бейджа, екран — список.
class MessagesPage extends Equatable {
  const MessagesPage({required this.count, required this.items});

  final int count;
  final List<Message> items;

  @override
  List<Object?> get props => [count, items];
}
