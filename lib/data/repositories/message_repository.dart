import '../../domain/models/messages_page.dart';
import '../services/message_api.dart';
import 'auth_repository.dart';

/// Джерело повідомлень користувача.
///
/// Сам не зберігає токен — бере його з [AuthRepository] перед кожним запитом.
class MessageRepository {
  MessageRepository({required MessageApi api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final MessageApi _api;
  final AuthRepository _auth;

  Future<MessagesPage> fetchMessages() {
    return _api.fetchMessages(accessToken: _requireToken());
  }

  /// Позначає повідомлення прочитаним.
  Future<void> markRead(int id) {
    return _api.markRead(accessToken: _requireToken(), id: id);
  }

  /// Відповідає на питання [answer] повідомлення [id].
  Future<void> answer({required int id, required String answer}) {
    return _api.answer(
      accessToken: _requireToken(),
      id: id,
      answer: answer,
    );
  }

  /// Звітує про виконання привычки за повідомленням [id].
  Future<void> habitAccomplish({
    required int id,
    required String date,
    required String status,
  }) {
    return _api.habitAccomplish(
      accessToken: _requireToken(),
      id: id,
      date: date,
      status: status,
    );
  }

  String _requireToken() {
    final token = _auth.tokenOrThrow;
    return token;
  }
}
