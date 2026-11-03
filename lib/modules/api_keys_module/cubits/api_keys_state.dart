part of 'api_keys_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class ApiKeysState extends Equatable {
  const ApiKeysState();

  @override
  List<Object?> get props => const [];
}

class ApiKeysLoading extends ApiKeysState {
  const ApiKeysLoading();
}

class ApiKeysReady extends ApiKeysState {
  const ApiKeysReady(this.keys);

  final List<ApiKey> keys;

  @override
  List<Object?> get props => [keys];
}

class ApiKeysFailed extends ApiKeysState {
  const ApiKeysFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
