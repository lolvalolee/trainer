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

  /// Текст останньої невдалої дії. Екран забирає його **один раз**, щоб не
  /// показувати ту саму помилку на кожній перебудові.
  String? takeError() {
    final current = state;
    if (current is! ConditionsReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  /// Видаляє умову. `false`, якщо сервер відмовив; текст помилки —
  /// в [takeError] (сервер сам пояснює причину в `detail`).
  ///
  /// При невдачі список не перечитуємо: він і так не змінився.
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

  /// Запамʼятовує текст помилки в стані, не втрачаючи список.
  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is ConditionsReady) emit(current.withError(message));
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
