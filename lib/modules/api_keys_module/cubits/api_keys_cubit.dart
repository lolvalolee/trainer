import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/api_key_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/api_key.dart';

part 'api_keys_state.dart';

/// Стан списку API-ключів.
///
/// Тягне список із репозиторію. Редагування й створення не передбачені —
/// лише видалення, після якого список перечитується.
class ApiKeysCubit extends Cubit<ApiKeysState> {
  ApiKeysCubit({required ApiKeyRepository repository})
      : _repository = repository,
        super(const ApiKeysLoading());

  final ApiKeyRepository _repository;

  Future<void> load() async {
    emit(const ApiKeysLoading());
    await _reload();
  }

  /// Створює ключ. `false`, якщо сервер відмовив.
  Future<bool> add({required String name, required String key}) async {
    try {
      await _repository.create(name: name, key: key);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
  }

  /// Видаляє ключ. `false`, якщо сервер відмовив.
  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException {
      return false;
    } on StateError {
      return false;
    }
  }

  /// Перечитує список, не скидаючи його в `Loading` (після видалення).
  Future<void> _reload() async {
    try {
      final keys = await _repository.fetchAll();
      if (isClosed) return;
      emit(ApiKeysReady(keys));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(ApiKeysFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(ApiKeysFailed(e.message));
    }
  }
}
