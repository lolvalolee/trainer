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
  const ApiKeysReady(this.keys, {this.error});

  final List<ApiKey> keys;

  /// Текст останньої невдалої дії (перечитування після дії). Екран показує
  /// його один раз через [ApiKeysCubit.takeError]. `null` — помилок немає.
  final String? error;

  ApiKeysReady withError(String? error) =>
      ApiKeysReady(keys, error: error);

  @override
  List<Object?> get props => [keys, error];
}

class ApiKeysFailed extends ApiKeysState {
  const ApiKeysFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
