import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/user_status_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/localized_value.dart';
import '../../../domain/models/user_status.dart';

part 'user_status_state.dart';

/// Список статусів користувача (`GET /api/user-status/`).
///
/// Дії з екрана: перемкнути `on`/`off` (`POST …/<pk>/switch/`) і видалити
/// (`DELETE …/<pk>/`). Після кожної дії перечитуємо список.
class UserStatusCubit extends Cubit<UserStatusState> {
  UserStatusCubit({required UserStatusRepository repository})
      : _repository = repository,
        super(const UserStatusLoading());

  final UserStatusRepository _repository;

  /// Перечитує список. Якщо дані вже є — не скидаємо в `Loading`, щоб не
  /// блимати спінером на кожному оновленні.
  Future<void> load() async {
    if (state is! UserStatusReady) emit(const UserStatusLoading());
    await _reload();
  }

  /// Текст останньої невдалої дії. Екран забирає його **один раз**.
  String? takeError() {
    final current = state;
    if (current is! UserStatusReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  /// Запамʼятовує текст помилки в стані, не втрачаючи список.
  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is UserStatusReady) emit(current.withError(message));
  }

  /// Створює статус із назвою [name]. `false`, якщо сервер відмовив.
  ///
  /// Назва приходить уже зашифрованою (`EncryptedTextField` робить це сам).
  Future<bool> create(LocalizedValue name) async {
    try {
      await _repository.create(name);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    if (isClosed) return true;
    await _reload();
    return true;
  }

  /// Перемикає статус [id]. `true`, якщо сервер підтвердив.
  ///
  /// Сервер повертає оновлений обʼєкт, тож список оновлюємо ним одразу —
  /// без повторного читання.
  Future<bool> toggle(int id) async {
    try {
      final updated = await _repository.switchStatus(id);
      if (isClosed) return true;
      final current = state;
      if (current is UserStatusReady) {
        emit(
          UserStatusReady([
            for (final status in current.statuses)
              if (status.id == id) updated else status,
          ]),
        );
      }
      return true;
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
  }

  /// Видаляє статус [id] і перечитує список. `false`, якщо сервер відмовив.
  Future<bool> delete(int id) async {
    try {
      await _repository.delete(id);
    } on AuthApiException catch (e) {
      _rememberError(e.message);
      return false;
    } on StateError catch (e) {
      _rememberError(e.message);
      return false;
    }
    if (isClosed) return true;
    final current = state;
    if (current is UserStatusReady) {
      emit(
        UserStatusReady([
          for (final status in current.statuses)
            if (status.id != id) status,
        ]),
      );
    }
    return true;
  }

  /// Перечитує список, не скидаючи його в `Loading`.
  Future<void> _reload() async {
    try {
      final statuses = await _repository.fetchAll();
      if (!isClosed) emit(UserStatusReady(statuses));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(UserStatusFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(UserStatusFailed(e.message));
    }
  }
}
