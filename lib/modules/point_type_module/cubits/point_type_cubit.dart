import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/point_type_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/localized_value.dart';
import '../../../domain/models/point_type.dart';

part 'point_type_state.dart';

/// The point type list (`GET /api/point-type/`).
///
/// Screen actions: create (`POST …/`) and delete (`DELETE …/<pk>/`).
class PointTypeCubit extends Cubit<PointTypeState> {
  PointTypeCubit({required PointTypeRepository repository})
      : _repository = repository,
        super(const PointTypeLoading());

  final PointTypeRepository _repository;

  /// Reloads the list. When data is already there it is not reset to `Loading`,
  /// so the spinner does not blink on every refresh.
  Future<void> load() async {
    if (state is! PointTypeReady) emit(const PointTypeLoading());
    await _reload();
  }

  /// The last failed action's text. The screen takes it **once**.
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

  /// Creates a point type. `false` when the server refused.
  ///
  /// [name] arrives already encrypted (the screen encrypts it); [extraData] holds
  /// the free-form fields from the `extra_data` tab.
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

  /// Creates or updates a point type (`id == null` means create).
  ///
  /// The list is reloaded on success. `false` when the server refused.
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

  /// Finds a point type by [id] in the current state (the list is already
  /// loaded).
  PointType? findById(int id) {
    final current = state;
    if (current is! PointTypeReady) return null;
    for (final item in current.pointTypes) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Deletes the point type [id]. `false` when the server refused.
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
