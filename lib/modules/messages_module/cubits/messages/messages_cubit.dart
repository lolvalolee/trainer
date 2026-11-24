import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/message_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/message.dart';
import '../../../../domain/models/user_socket_message.dart';
import '../../../../utils/json.dart';
import '../../../core/user_socket_cubit.dart';

part 'messages_state.dart';

/// The state of the message list.
///
/// It only pulls the list from the repository and turns the result into a
/// state.
///
/// It also listens to [UserSocketCubit]: when the socket reports changes of
/// objects of type [Message.verboseName], the list is updated in place (upsert),
/// without another request to the server.
class MessagesCubit extends Cubit<MessagesState> {
  MessagesCubit({
    required MessageRepository repository,
    UserSocketCubit? userSocket,
  })  : _repository = repository,
        super(const MessagesLoading()) {
    _socketSub = userSocket?.itemsChanged.listen(_onSocketMessage);
  }

  final MessageRepository _repository;
  StreamSubscription<UserSocketMessage>? _socketSub;

  Future<void> load() async {
    // Not reset to `Loading` when data is already there: the bar shows a badge,
    // and blinking a spinner on every reload is not worth it.
    if (state is! MessagesReady) emit(const MessagesLoading());
    try {
      final page = await _repository.fetchMessages();
      if (isClosed) return;
      emit(MessagesReady(page.items, count: page.count));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(MessagesFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(MessagesFailed(e.message));
    }
  }

  /// Marks a message as read, drops it from the list and decrements the counter
  /// (for the badge). Returns `true` on success.
  Future<bool> markRead(int id) async {
    try {
      await _repository.markRead(id);
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
    _removeFromList(id);
    return true;
  }

  /// Answers the question [answer] of the message [id]
  /// (`notification_question`). On success the message is dropped from the
  /// list.
  Future<bool> answer({required int id, required String answer}) async {
    try {
      await _repository.answer(id: id, answer: answer);
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
    _removeFromList(id);
    return true;
  }

  /// Reports the habit completion for the message [id]
  /// (`POST /api/message/<id>/habit-accomplish/`). Returns `true` on success.
  ///
  /// On success the message counts as handled — it is dropped from the list,
  /// exactly as on "read".
  Future<bool> accomplish({
    required int id,
    required String date,
    required String status,
  }) async {
    try {
      await _repository.habitAccomplish(id: id, date: date, status: status);
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
    _removeFromList(id);
    return true;
  }

  /// Drops the message [id] from the state and decrements the counter (for the
  /// badge).
  void _removeFromList(int id) {
    if (isClosed) return;
    final current = state;
    if (current is MessagesReady) {
      emit(
        MessagesReady(
          [
            for (final message in current.messages)
              if (message.id != id) message,
          ],
          count: (current.count - 1).clamp(0, current.count),
        ),
      );
    }
  }

  /// Handles a socket message: message changes update the list. Other
  /// `objectType`s are ignored.
  ///
  /// Only the desktop transport ([Message.transportDesktop]) is taken, and only
  /// unread messages: a read one is not added, and an existing one is dropped.
  void _onSocketMessage(UserSocketMessage message) {
    if (message.objectType != Message.verboseName) return;

    // Only "desktop" changes are parsed; the rest do not matter. One malformed
    // item must not break the others, hence the try.
    final incoming = <Message>[];
    for (final item in message.data) {
      final map = asMap(item);
      if (map == null) continue;
      try {
        final parsed = Message.fromJson(map);
        if (parsed.transport == Message.transportDesktop) {
          incoming.add(parsed);
        }
      } catch (_) {
        // A malformed item is skipped.
      }
    }
    if (incoming.isEmpty) return;

    // Update only once the list is on screen: otherwise `load()` brings fresh
    // data anyway.
    final state = this.state;
    if (state is! MessagesReady || isClosed) return;

    // TODO: the counter is left as is for now — deal with it separately.
    final merged = _merge(state.messages, incoming);
    emit(MessagesReady(merged, count: state.count));
  }

  /// Merges [incoming] into [current] by `id`: unread ones are added or
  /// replaced, read ones dropped. The counter equals the list length.
  ///
  /// Objects absent from [incoming] stay as they were.
  List<Message> _merge(List<Message> current, List<Message> incoming) {
    final byId = {for (final message in current) message.id: message};
    for (final message in incoming) {
      if (message.isRead) {
        byId.remove(message.id);
      } else {
        byId[message.id] = message;
      }
    }
    return byId.values.toList();
  }

  @override
  Future<void> close() async {
    await _socketSub?.cancel();
    return super.close();
  }
}

