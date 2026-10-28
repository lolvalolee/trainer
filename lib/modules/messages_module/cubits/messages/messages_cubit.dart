import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/message_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/message.dart';

part 'messages_state.dart';

/// Стан списку повідомлень.
///
/// Лише тягне список із репозиторію й перекладає результат у стан.
class MessagesCubit extends Cubit<MessagesState> {
  MessagesCubit({required MessageRepository repository})
      : _repository = repository,
        super(const MessagesLoading());

  final MessageRepository _repository;

  Future<void> load() async {
    // Не скидаємо у `Loading`, якщо вже маємо дані: панель показує бейдж, і
    // блимати спінером на кожному перечитуванні не варто.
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

  /// Позначає повідомлення прочитаним, прибирає його зі списку й зменшує
  /// лічильник (для бейджа). Повертає `true` при успіху.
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

  /// Звітує про виконання привычки за повідомленням [id]
  /// (`POST /api/message/<id>/habit-accomplish/`). Повертає `true` при успіху.
  ///
  /// Після успіху повідомлення вважається обробленим — прибираємо його зі
  /// списку, як і при «прочитати».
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

  /// Прибирає повідомлення [id] зі стану й зменшує лічильник (для бейджа).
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
}
