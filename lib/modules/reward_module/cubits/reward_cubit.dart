import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/reward_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/localized_value.dart';
import '../../../domain/models/reward.dart';

part 'reward_state.dart';

/// Список нагород (`GET /api/reward/`).
///
/// Дії з екрана: створити, змінити назву, видалити. Після кожної — перечитуємо
/// список.
class RewardCubit extends Cubit<RewardState> {
  RewardCubit({required RewardRepository repository})
      : _repository = repository,
        super(const RewardLoading());

  final RewardRepository _repository;

  /// Перечитує список. Якщо дані вже є — не скидаємо в `Loading`, щоб не
  /// блимати спінером на кожному оновленні.
  Future<void> load() async {
    if (state is! RewardReady) emit(const RewardLoading());
    await _reload();
  }

  /// Текст останньої невдалої дії. Екран забирає його **один раз**.
  String? takeError() {
    final current = state;
    if (current is! RewardReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is RewardReady) emit(current.withError(message));
  }

  /// Знаходить нагороду за [id] у поточному стані.
  Reward? findById(int id) {
    final current = state;
    if (current is! RewardReady) return null;
    for (final reward in current.rewards) {
      if (reward.id == id) return reward;
    }
    return null;
  }

  /// Створює ([id] == `null`) або оновлює нагороду. `false`, якщо сервер
  /// відмовив.
  Future<bool> save({int? id, required LocalizedValue name}) async {
    try {
      if (id == null) {
        await _repository.create(name);
      } else {
        await _repository.update(id, name);
      }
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

  /// Видаляє нагороду [id]. `false`, якщо сервер відмовив.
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
    if (current is RewardReady) {
      emit(
        RewardReady([
          for (final reward in current.rewards)
            if (reward.id != id) reward,
        ]),
      );
    }
    return true;
  }

  Future<void> _reload() async {
    try {
      final rewards = await _repository.fetchAll();
      if (!isClosed) emit(RewardReady(rewards));
    } on AuthApiException catch (e) {
      if (!isClosed) {
        emit(RewardFailed(e.message, isAuthProblem: e.isAuthProblem));
      }
    } on StateError catch (e) {
      // `tokenOrThrow` кидає `StateError`, коли токена немає — теж про доступ.
      if (!isClosed) emit(RewardFailed(e.message, isAuthProblem: true));
    }
  }
}
