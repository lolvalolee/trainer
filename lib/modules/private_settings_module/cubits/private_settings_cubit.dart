import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/private_settings_repository.dart';
import '../../../data/services/auth_api.dart';
import '../../../domain/models/private_settings.dart';

part 'private_settings_state.dart';

/// The state of the private settings.
///
/// It loads the single record and saves the changes. The server is the source
/// of truth: after a successful save the returned record is kept.
class PrivateSettingsCubit extends Cubit<PrivateSettingsState> {
  PrivateSettingsCubit({required PrivateSettingsRepository repository})
      : _repository = repository,
        super(const PrivateSettingsLoading());

  final PrivateSettingsRepository _repository;

  /// Loads the settings. Called when the screen opens.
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

  /// Saves the new `handler_repo` value.
  ///
  /// Returns `true` on success. On an error it keeps the current state and
  /// returns `false`, so the screen shows a message.
  /// The text of the last save error — taken once.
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
