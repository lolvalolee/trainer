import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/point_type_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/localized_value.dart';
import '../../../domain/models/point_type.dart';

part 'point_type_state.dart';

/// Список типів нагород (`GET /api/point-type/`).
///
/// Дії з екрана: створити (`POST …/`) і видалити (`DELETE …/<pk>/`).
class PointTypeCubit extends Cubit<PointTypeState> {
  PointTypeCubit({required PointTypeRepository repository})
      : _repository = repository,
        super(const PointTypeLoading());

  final PointTypeRepository _repository;

  /// Перечитує список. Якщо дані вже є — не скидаємо в `Loading`, щоб не
  /// блимати спінером на кожному оновленні.
  Future<void> load() async {
    if (state is! PointTypeReady) emit(const PointTypeLoading());
    await _reload();
  }

  /// Текст останньої невдалої дії. Екран забирає його **один раз**.
  String? takeError() {
    final current = state;
    if (current is! PointTypeReady || current.error == null) return null;
    final error = current.error;
    emit(current.withError(null));
    return error;
  }

  void _rememberError(String message) {
    if (isClosed) return;
    final current = state;
    if (current is PointTypeReady) emit(current.withError(message));
  }

  /// Створює тип нагороди. `false`, якщо сервер відмовив.
  ///
  /// [name] приходить уже зашифрованою (шифрує екран), [extraData] — довільні
  /// поля з таба `extra_data`.
  Future<bool> create(
    LocalizedValue name,
    Map<String, dynamic> extraData,
  ) async {
    try {
      await _repository.create(name, extraData);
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

  /// Створює або оновлює тип нагороди (`id == null` → створення).
  ///
  /// Після успіху перечитує список. `false`, якщо сервер відмовив.
  Future<bool> save({
    int? id,
    required LocalizedValue name,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      if (id == null) {
        await _repository.create(name, extraData);
      } else {
        await _repository.update(id, name, extraData);
      }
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

  /// Знаходить тип нагороди за [id] у поточному стані (список уже завантажено).
  PointType? findById(int id) {
    final current = state;
    if (current is! PointTypeReady) return null;
    for (final item in current.pointTypes) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Видаляє тип нагороди [id]. `false`, якщо сервер відмовив.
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
    if (current is PointTypeReady) {
      emit(
        PointTypeReady([
          for (final item in current.pointTypes)
            if (item.id != id) item,
        ]),
      );
    }
    return true;
  }

  Future<void> _reload() async {
    try {
      final pointTypes = await _repository.fetchAll();
      if (!isClosed) emit(PointTypeReady(pointTypes));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(PointTypeFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(PointTypeFailed(e.message));
    }
  }
}
