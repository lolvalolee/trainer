import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/script_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/script.dart';

part 'scripts_state.dart';

/// Стан списку скриптів.
///
/// Лише тягне список із репозиторію й перекладає результат у стан.
class ScriptsCubit extends Cubit<ScriptsState> {
  ScriptsCubit({required ScriptRepository repository})
      : _repository = repository,
        super(const ScriptsLoading());

  final ScriptRepository _repository;

  /// Перечитує список. Якщо дані вже є — не скидаємо в `Loading`.
  Future<void> load() async {
    if (state is! ScriptsReady) emit(const ScriptsLoading());
    try {
      final scripts = await _repository.fetchScripts();
      if (isClosed) return;
      emit(ScriptsReady(scripts));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(ScriptsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(ScriptsFailed(e.message));
    }
  }

  /// Текст останньої невдалої дії. Екран забирає його **один раз**.
  String? takeError() {
    final current = state;
    if (current is! ScriptsReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  /// Запамʼятовує текст помилки в стані, не втрачаючи список.
  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is ScriptsReady) emit(current.withError(message));
  }

  /// Створює скрипт-обробник і перечитує список.
  ///
  /// Повертає `true` при успіху.
  Future<bool> create({
    required String path,
    required String name,
    required String description,
    int? maxOutgoingRequests,
    required bool disabled,
  }) async {
    try {
      await _repository.createScript(
        path: path,
        name: name,
        description: description,
        maxOutgoingRequests: maxOutgoingRequests,
        disabled: disabled,
      );
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    await load();
    return true;
  }

  /// Запускає скрипт [id]. Повертає `true` при успіху.
  Future<bool> execute(int id) async {
    try {
      await _repository.executeScript(id);
      return true;
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
  }

  /// Видаляє скрипт [id]. `true` при успіху.
  ///
  /// Одразу прибираємо зі списку, щоб інтерфейс реагував без затримки.
  Future<bool> delete(int id) async {
    try {
      await _repository.deleteScript(id);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    final state = this.state;
    if (state is ScriptsReady && !isClosed) {
      emit(
        ScriptsReady([
          for (final script in state.scripts)
            if (script.id != id) script,
        ]),
      );
    }
    return true;
  }
}
