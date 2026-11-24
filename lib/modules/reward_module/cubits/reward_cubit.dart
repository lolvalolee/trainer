import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/reward_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/localized_value.dart';
import '../../../domain/models/reward.dart';

part 'reward_state.dart';

/// The reward list (`GET /api/reward/`).
///
/// Screen actions: create, rename, delete. Each one is followed by a reload of
/// the list.
class RewardCubit extends Cubit<RewardState> {
  RewardCubit({required RewardRepository repository})
      : _repository = repository,
        super(const RewardLoading());

  final RewardRepository _repository;

  /// Reloads the list. When data is already there it is not reset to
  /// `Loading`, so the spinner does not blink on every refresh.
  Future<void> load() async {
    if (state is! RewardReady) emit(const RewardLoading());
    await _reload();
  }

  /// The last failed action's text. The screen takes it **once**.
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

  /// Finds a reward by [id] in the current state.
  Reward? findById(int id) {
    final current = state;
    if (current is! RewardReady) return null;
    for (final reward in current.rewards) {
      if (reward.id == id) return reward;
    }
    return null;
  }

  /// Creates (`id == null`) or updates a reward. `false` when the server
  /// refused.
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

  /// Deletes the reward [id]. `false` when the server refused.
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
      // `tokenOrThrow` throws `StateError` when there is no token — also an
      // access problem.
      if (!isClosed) emit(RewardFailed(e.message, isAuthProblem: true));
    }
  }
}
