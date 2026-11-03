import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/condition_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/condition.dart';

part 'conditions_state.dart';

/// Стан списку умов.
///
/// Тягне всі умови одразу (без фільтра по обʼєкту) — це екран-огляд з
/// пункту «Інструменти». Записи лише читаються: редагування й видалення
/// на цьому екрані не передбачені.
class ConditionsCubit extends Cubit<ConditionsState> {
  ConditionsCubit({required ConditionRepository repository})
      : _repository = repository,
        super(const ConditionsLoading());

  final ConditionRepository _repository;

  /// Видаляє умову й перечитує список. `false`, якщо сервер відмовив.
  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
  }

  Future<void> load() async {
    emit(const ConditionsLoading());
    await _reload();
  }

  /// Перечитує список, не скидаючи його в `Loading` (після видалення).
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
