part of 'reward_point_price_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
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

  /// Текст останньої невдалої дії. `null` — помилок немає.
  final String? error;

  RewardPointPriceReady withError(String? error) =>
      RewardPointPriceReady(prices, error: error);

  @override
  List<Object?> get props => [prices, error];
}

class RewardPointPriceFailed extends RewardPointPriceState {
  const RewardPointPriceFailed(this.message, {this.isAuthProblem = false});

  final String message;

  /// Помилка доступу (401/403 або немає токена) — екран запропонує вхід.
  final bool isAuthProblem;

  @override
  List<Object?> get props => [message, isAuthProblem];
}
