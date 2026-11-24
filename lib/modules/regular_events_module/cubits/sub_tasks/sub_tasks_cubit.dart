import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/sub_task_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/sub_task.dart';

part 'sub_tasks_state.dart';

/// The sub-tasks tab of a regular event
/// (`GET /api/subtask/?regular_event=<id>`).
///
/// A cubit of its own rather than a field of `RegularEventDetailCubit`:
/// sub-tasks have their own actions (create / update / delete), and a failure of
/// one of them must not touch the events and conditions tabs.
///
/// Action errors live in the state ([SubTasksReady]) and are handed out once
/// through [takeError] — the list does not disappear because of them.
class SubTasksCubit extends Cubit<SubTasksState> {
  SubTasksCubit({required SubTaskRepository repository})
      : _repository = repository,
        super(const SubTasksLoading());

  /// The id of the regular event the sub-tasks belong to.
  ///
  /// Set by the first [load] (or changed when the screen moves to another event)
  /// and used by the `create` action.
  int _regularEventId = 0;

  /// The id passed to the last [load] — for the actions that need it.
  int get regularEventId => _regularEventId;

  final SubTaskRepository _repository;

  /// The last create or update error — handed out once.
  String? _error;

  String? takeError() {
    final error = _error;
    _error = null;
    return error;
  }

  /// Loads the sub-tasks of the regular event [regularEventId].
  ///
  /// A repeated call (after saving or deleting) does not reset the list to
  /// `Loading`: the old list stays on screen until the new one arrives.
  Future<void> load(int regularEventId) async {
    _regularEventId = regularEventId;
    if (state is! SubTasksReady) emit(const SubTasksLoading());

    try {
      final items = await _repository.fetchByRegularEvent(regularEventId);
      if (isClosed) return;
      emit(SubTasksReady(items));
    } on AuthApiException catch (e) {
      if (isClosed) return;
      _emitError(e.message);
    } on StateError catch (e) {
      if (isClosed) return;
      _emitError(e.message);
    } catch (e) {
      // A response parsing failure must be shown too, not leave the tab in
      // endless loading.
      if (isClosed) return;
      _emitError('$e');
    }
  }

  /// Creates a sub-task and reloads the list. `true` means success.
  Future<bool> create({
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    _error = null;
    try {
      await _repository.create(
        regularEventId: _regularEventId,
        title: title,
        description: description,
        status: status,
      );
    } on AuthApiException catch (e) {
      _error = e.message;
      return false;
    } on StateError catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    }
    await load(_regularEventId);
    return true;
  }

  /// Updates the sub-task [pk] (`PUT`, a full replacement) and reloads the
  /// list.
  Future<bool> update(
    int pk, {
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    _error = null;
    try {
      await _repository.update(
        pk,
        title: title,
        description: description,
        status: status,
      );
    } on AuthApiException catch (e) {
      _error = e.message;
      return false;
    } on StateError catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    }
    await load(_regularEventId);
    return true;
  }

  /// Deletes the sub-task [pk] and reloads the list.
  Future<bool> delete(int pk) async {
    _error = null;
    try {
      await _repository.delete(pk);
    } on AuthApiException catch (e) {
      _error = e.message;
      return false;
    } on StateError catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    }
    await load(_regularEventId);
    return true;
  }

  /// Puts the error into a ready list; in `Loading`/`Failed` it switches to
  /// `Failed`, because there is nothing left to show.
  void _emitError(String message) {
    final current = state;
    if (current is SubTasksReady) {
      emit(current.copyWith(error: message));
    } else {
      emit(SubTasksFailed(message));
    }
  }
}
