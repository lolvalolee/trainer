part of 'reward_point_price_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class RewardPointPriceState extends Equatable {
  const RewardPointPriceState();

  @override
  List<Object?> get props => const [];
}

class RewardPointPriceLoading extends RewardPointPriceState {
  const RewardPointPriceLoading();
}

class RewardPointPriceReady extends RewardPointPriceState {
  const RewardPointPriceReady(this.prices, {this.error});

  final List<RewardPointPrice> prices;

  /// The last failed action's text. `null` means no errors.
  final String? error;

  RewardPointPriceReady withError(String? error) =>
      RewardPointPriceReady(prices, error: error);

  @override
  List<Object?> get props => [prices, error];
}

class RewardPointPriceFailed extends RewardPointPriceState {
  const RewardPointPriceFailed(this.message, {this.isAuthProblem = false});

  final String message;

  /// An access problem (401/403 or no token) — the screen offers signing in.
  final bool isAuthProblem;

  @override
  List<Object?> get props => [message, isAuthProblem];
}
