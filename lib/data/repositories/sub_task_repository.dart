import '../../domain/models/localized_value.dart';
import '../../domain/models/sub_task.dart';
import '../services/sub_task_api.dart';
import 'auth_repository.dart';

/// The source of a regular event's sub-tasks (`/api/subtask/`).
///
/// It does not store the token itself — it takes it from [AuthRepository]
/// before every request, so the token is always current.
class SubTaskRepository {
  SubTaskRepository({
    required SubTaskApi api,
    required AuthRepository auth,
  })  : _api = api,
        _auth = auth;

  final SubTaskApi _api;
  final AuthRepository _auth;

  Future<List<SubTask>> fetchByRegularEvent(int regularEventId) =>
      _api.fetchByRegularEvent(
        accessToken: _auth.tokenOrThrow,
        regularEventId: regularEventId,
      );

  Future<SubTask> create({
    required int regularEventId,
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) =>
      _api.create(
        accessToken: _auth.tokenOrThrow,
        regularEventId: regularEventId,
        title: title,
        description: description,
        status: status,
      );

  /// `PUT`: the server accepts no `PATCH`, so every field is sent.
  Future<SubTask> update(
    int pk, {
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) =>
      _api.update(
        accessToken: _auth.tokenOrThrow,
        pk: pk,
        title: title,
        description: description,
        status: status,
      );

  Future<void> delete(int pk) =>
      _api.delete(accessToken: _auth.tokenOrThrow, pk: pk);
}
