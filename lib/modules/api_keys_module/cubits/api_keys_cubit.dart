import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/api_key_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/api_key.dart';

part 'api_keys_state.dart';

/// The state of the API key list.
///
/// It pulls the list from the repository. Creating is a separate form and
/// editing is not supported — from here it is the delete only, after which the
/// list is reloaded.
class ApiKeysCubit extends Cubit<ApiKeysState> {
  ApiKeysCubit({required ApiKeyRepository repository})
      : _repository = repository,
        super(const ApiKeysLoading());

  final ApiKeyRepository _repository;

  Future<void> load() async {
    emit(const ApiKeysLoading());
    await _reload();
  }

  /// Creates a key. `false` when the server refused; the error text is in
  /// [takeError].
  Future<bool> add({required String name, required String key}) async {
    try {
      await _repository.create(name: name, key: key);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
  }

  /// The text of the last failed action. The screen takes it **once**.
  String? takeError() {
    final current = state;
    if (current is! ApiKeysReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  /// Deletes a key. `false` when the server refused; the error text is in
  /// [takeError].
  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
      if (isClosed) return true;
      await _reload();
      return true;
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
  }

  /// Remembers the error text in the state without losing the list.
  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is ApiKeysReady) emit(current.withError(message));
  }

  /// Reloads the list without dropping it to `Loading` (after a delete).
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
