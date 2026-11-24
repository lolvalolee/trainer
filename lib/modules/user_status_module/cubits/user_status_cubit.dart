import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/user_status_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/localized_value.dart';
import '../../../domain/models/user_status.dart';

part 'user_status_state.dart';

/// The user status list (`GET /api/user-status/`).
///
/// The screen's actions: toggle `on`/`off` (`POST …/<pk>/switch/`) and delete
/// (`DELETE …/<pk>/`). The list is reloaded after each action.
class UserStatusCubit extends Cubit<UserStatusState> {
  UserStatusCubit({required UserStatusRepository repository})
      : _repository = repository,
        super(const UserStatusLoading());

  final UserStatusRepository _repository;

  /// Reloads the list. When the data is already there it does not fall back to
  /// `Loading`, so the spinner does not flash on every refresh.
  Future<void> load() async {
    if (state is! UserStatusReady) emit(const UserStatusLoading());
    await _reload();
  }

  /// The text of the last failed action. The screen takes it **once**.
  String? takeError() {
    final current = state;
    if (current is! UserStatusReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  /// Remembers the error text in the state without losing the list.
  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is UserStatusReady) emit(current.withError(message));
  }

  /// Creates a status with the name [name]. `false` when the server refused.
  ///
  /// The name arrives already encrypted (`EncryptedTextField` does that).
  Future<bool> create(LocalizedValue name) async {
    try {
      await _repository.create(name);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    if (isClosed) return true;
    await _reload();
    return true;
  }

  /// Toggles the status [id]. `true` when the server confirmed it.
  ///
  /// The server returns the updated object, so the list is updated with it right
  /// away — no second read.
  Future<bool> toggle(int id) async {
    try {
      final updated = await _repository.switchStatus(id);
      if (isClosed) return true;
      final current = state;
      if (current is UserStatusReady) {
        emit(
          UserStatusReady([
            for (final status in current.statuses)
              if (status.id == id) updated else status,
          ]),
        );
      }
      return true;
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
  }

  /// Deletes the status [id] and reloads the list. `false` when the server
  /// refused.
  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    if (isClosed) return true;
    final current = state;
    if (current is UserStatusReady) {
      emit(
        UserStatusReady([
          for (final status in current.statuses)
            if (status.id != id) status,
        ]),
      );
    }
    return true;
  }

  /// Reloads the list without dropping it to `Loading`.
  Future<void> _reload() async {
    try {
      final statuses = await _repository.fetchAll();
      if (!isClosed) emit(UserStatusReady(statuses));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(UserStatusFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(UserStatusFailed(e.message));
    }
  }
}
