part of 'reward_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class RewardState extends Equatable {
  const RewardState();

  @override
  List<Object?> get props => const [];
}

class RewardLoading extends RewardState {
  const RewardLoading();
}

class RewardReady extends RewardState {
  const RewardReady(this.rewards, {this.error});

  final List<Reward> rewards;

  /// Текст останньої невдалої дії. Екран показує його один раз через
  /// [RewardCubit.takeError]. `null` — помилок немає.
  final String? error;

  RewardReady withError(String? error) => RewardReady(rewards, error: error);

  @override
  List<Object?> get props => [rewards, error];
}

class RewardFailed extends RewardState {
  const RewardFailed(this.message, {this.isAuthProblem = false});

  final String message;

  /// Помилка доступу (401/403 або немає токена) — екран запропонує вхід.
  final bool isAuthProblem;

  @override
  List<Object?> get props => [message, isAuthProblem];
}
