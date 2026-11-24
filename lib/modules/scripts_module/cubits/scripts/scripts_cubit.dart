import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/script_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/script.dart';

part 'scripts_state.dart';

/// The state of the script list.
///
/// It only pulls the list from the repository and turns the result into state.
class ScriptsCubit extends Cubit<ScriptsState> {
  ScriptsCubit({required ScriptRepository repository})
      : _repository = repository,
        super(const ScriptsLoading());

  final ScriptRepository _repository;

  /// Reloads the list. When the data is already there it does not fall back to
  /// `Loading`.
  Future<void> load() async {
    if (state is! ScriptsReady) emit(const ScriptsLoading());
    try {
      final scripts = await _repository.fetchScripts();
      if (isClosed) return;
      emit(ScriptsReady(scripts));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(ScriptsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(ScriptsFailed(e.message));
    }
  }

  /// The text of the last failed action. The screen takes it **once**.
  String? takeError() {
    final current = state;
    if (current is! ScriptsReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  /// Remembers the error text in the state without losing the list.
  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is ScriptsReady) emit(current.withError(message));
  }

  /// Creates a script handler and reloads the list.
  ///
  /// Returns `true` on success.
  Future<bool> create({
    required String path,
    required String name,
    required String description,
    int? maxOutgoingRequests,
    required bool disabled,
  }) async {
    try {
      await _repository.createScript(
        path: path,
        name: name,
        description: description,
        maxOutgoingRequests: maxOutgoingRequests,
        disabled: disabled,
      );
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    await load();
    return true;
  }

  /// Runs the script [id]. Returns `true` on success.
  Future<bool> execute(int id) async {
    try {
      await _repository.executeScript(id);
      return true;
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
  }

  /// Deletes the script [id]. `true` on success.
  ///
  /// It is removed from the list at once, so the UI reacts without a delay.
  Future<bool> delete(int id) async {
    try {
      await _repository.deleteScript(id);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    final state = this.state;
    if (state is ScriptsReady && !isClosed) {
      emit(
        ScriptsReady([
          for (final script in state.scripts)
            if (script.id != id) script,
        ]),
      );
    }
    return true;
  }
}
