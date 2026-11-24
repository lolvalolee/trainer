import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/condition_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/condition.dart';

part 'conditions_state.dart';

/// The state of the condition list.
///
/// It pulls every condition at once (no filter by object) — this is the
/// overview screen under "Tools". The entries are read and deleted from here;
/// editing is not supported.
class ConditionsCubit extends Cubit<ConditionsState> {
  ConditionsCubit({required ConditionRepository repository})
      : _repository = repository,
        super(const ConditionsLoading());

  final ConditionRepository _repository;

  /// The text of the last failed action. The screen takes it **once**, so the
  /// same error is not shown on every rebuild.
  String? takeError() {
    final current = state;
    if (current is! ConditionsReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  /// Deletes a condition. `false` when the server refused; the error text is in
  /// [takeError] (the server explains the reason in `detail`).
  ///
  /// On failure the list is not reloaded: it did not change anyway.
  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
  }

  /// Remembers the error text in the state without losing the list.
  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is ConditionsReady) emit(current.withError(message));
  }

  Future<void> load() async {
    emit(const ConditionsLoading());
    await _reload();
  }

  /// Reloads the list without dropping it to `Loading` (after a delete).
  Future<void> _reload() async {
    try {
      final conditions = await _repository.fetchAll();
      if (isClosed) return;
      emit(ConditionsReady(conditions));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(ConditionsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(ConditionsFailed(e.message));
    }
  }
}
