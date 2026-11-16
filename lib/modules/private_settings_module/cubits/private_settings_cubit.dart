import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/private_settings_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/private_settings.dart';

part 'private_settings_state.dart';

/// Стан приватних налаштувань.
///
/// Завантажує єдиний запис і зберігає зміни. Джерело правди — сервер:
/// після успішного збереження тримаємо повернений запис.
class PrivateSettingsCubit extends Cubit<PrivateSettingsState> {
  PrivateSettingsCubit({required PrivateSettingsRepository repository})
      : _repository = repository,
        super(const PrivateSettingsLoading());

  final PrivateSettingsRepository _repository;

  /// Завантажує налаштування. Викликається при відкритті екрана.
  Future<void> load() async {
    emit(const PrivateSettingsLoading());
    try {
      final settings = await _repository.fetchSettings();
      if (!isClosed) emit(PrivateSettingsReady(settings));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(PrivateSettingsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(PrivateSettingsFailed(e.message));
    }
  }

  /// Зберігає нове значення `handler_repo`.
  ///
  /// Повертає `true` у разі успіху. При помилці лишає поточний стан і
  /// повертає `false`, щоб екран показав повідомлення.
  /// Текст последней ошибки сохранения — забирается один раз.
  String? _saveError;

  String? takeSaveError() {
    final error = _saveError;
    _saveError = null;
    return error;
  }

  Future<bool> save({required String handlerRepo}) async {
    try {
      final updated =
          await _repository.updateSettings(handlerRepo: handlerRepo);
      if (!isClosed) emit(PrivateSettingsReady(updated));
      return true;
    } on AuthApiException catch (e) {
      _saveError = e.message;
      return false;
    } on StateError catch (e) {
      _saveError = e.message;
      return false;
    }
  }
}
