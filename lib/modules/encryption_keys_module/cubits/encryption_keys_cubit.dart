import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/encryption_key_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/encryption_key.dart';

part 'encryption_keys_state.dart';

/// Стан списку ключів шифрування.
///
/// Тягне список із репозиторію. Після створення чи видалення перечитує список
/// цілком — джерело правди лишається сервер, як і в інших кубітах.
class EncryptionKeysCubit extends Cubit<EncryptionKeysState> {
  EncryptionKeysCubit({required EncryptionKeyRepository repository})
      : _repository = repository,
        super(const EncryptionKeysLoading());

  final EncryptionKeyRepository _repository;

  Future<void> load() async {
    emit(const EncryptionKeysLoading());
    await _reload();
  }

  /// Створює ключ. Повертає `false`, якщо сервер відмовив.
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

  /// Видаляє ключ. Повертає `false`, якщо сервер відмовив.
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

  /// Тихо перечитує ключі: без [EncryptionKeysLoading] і без
  /// [EncryptionKeysFailed] — інакше після помилки форми лишились би без ключів.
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
