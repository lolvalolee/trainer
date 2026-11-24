import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/encryption_key_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/encryption_key.dart';

part 'encryption_keys_state.dart';

/// The state of the encryption key list.
///
/// It pulls the list from the repository. After creating or deleting it
/// re-reads the whole list — the server stays the source of truth, as in the
/// other cubits.
class EncryptionKeysCubit extends Cubit<EncryptionKeysState> {
  EncryptionKeysCubit({required EncryptionKeyRepository repository})
      : _repository = repository,
        super(const EncryptionKeysLoading());

  final EncryptionKeyRepository _repository;

  Future<void> load() async {
    emit(const EncryptionKeysLoading());
    await _reload();
  }

  /// Creates a key. Returns `false` when the server refuses.
  Future<bool> add({required String name, String? checkPhrase}) async {
    try {
      await _repository.createKey(name: name, checkPhrase: checkPhrase);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
  }

  /// Deletes a key. Returns `false` when the server refuses.
  Future<bool> delete(int id) async {
    try {
      await _repository.deleteKey(id);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
  }

  /// Silently re-reads the keys: without [EncryptionKeysLoading] and without
  /// [EncryptionKeysFailed] — otherwise a form would be left without keys after
  /// an error.
  Future<void> refresh() => _reload(emitFailure: false);

  Future<void> _reload({bool emitFailure = true}) async {
    try {
      final keys = await _repository.fetchKeys();
      if (isClosed) return;
      emit(EncryptionKeysReady(keys));
    } on AuthApiException catch (e) {
      if (!isClosed && emitFailure) emit(EncryptionKeysFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed && emitFailure) emit(EncryptionKeysFailed(e.message));
    }
  }
}
