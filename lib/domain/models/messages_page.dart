import 'package:equatable/equatable.dart';

import 'message.dart';

/// A page of messages: the list itself and the total from the pagination.
///
/// `count` arrives in the same response as `results`, so it is taken right away
/// without a separate request. The app bar uses `count` for the badge, the
/// screen the list.
class MessagesPage extends Equatable {
  const MessagesPage({required this.count, required this.items});

  final int count;
  final List<Message> items;

  @override
  List<Object?> get props => [count, items];
}
