part of 'encryption_keys_cubit.dart';

/// `sealed` — the compiler makes sure a `switch` handles every state.
sealed class EncryptionKeysState extends Equatable {
  const EncryptionKeysState();

  @override
  List<Object?> get props => const [];
}

class EncryptionKeysLoading extends EncryptionKeysState {
  const EncryptionKeysLoading();
}

class EncryptionKeysReady extends EncryptionKeysState {
  const EncryptionKeysReady(this.keys);

  final List<EncryptionKey> keys;

  @override
  List<Object?> get props => [keys];
}

class EncryptionKeysFailed extends EncryptionKeysState {
  const EncryptionKeysFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
