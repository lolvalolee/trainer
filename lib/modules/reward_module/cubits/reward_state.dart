part of 'reward_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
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

  /// The last failed action's text. The screen shows it once through
  /// [RewardCubit.takeError]. `null` means no errors.
  final String? error;

  RewardReady withError(String? error) => RewardReady(rewards, error: error);

  @override
  List<Object?> get props => [rewards, error];
}

class RewardFailed extends RewardState {
  const RewardFailed(this.message, {this.isAuthProblem = false});

  final String message;

  /// An access problem (401/403 or no token) — the screen offers signing in.
  final bool isAuthProblem;

  @override
  List<Object?> get props => [message, isAuthProblem];
}
