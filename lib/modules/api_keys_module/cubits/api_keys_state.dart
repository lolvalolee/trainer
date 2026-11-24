part of 'api_keys_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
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

  /// The text of the last failed action (a reload after an action). The screen
  /// shows it once through [ApiKeysCubit.takeError]. `null` means no errors.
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
