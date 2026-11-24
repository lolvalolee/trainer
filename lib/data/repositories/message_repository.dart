import '../../domain/models/messages_page.dart';
import '../services/message_api.dart';
import 'auth_repository.dart';

/// The source of the user's messages.
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class MessageRepository {
  MessageRepository({required MessageApi api, required AuthRepository auth})
      : _api = api,
        _auth = auth;

  final MessageApi _api;
  final AuthRepository _auth;

  Future<MessagesPage> fetchMessages() {
    return _api.fetchMessages(accessToken: _requireToken());
  }

  /// Marks a message as read.
  Future<void> markRead(int id) {
    return _api.markRead(accessToken: _requireToken(), id: id);
  }

  /// Answers the question [id] with [answer].
  Future<void> answer({required int id, required String answer}) {
    return _api.answer(
      accessToken: _requireToken(),
      id: id,
      answer: answer,
    );
  }

  /// Reports a habit completion from the message [id].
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
