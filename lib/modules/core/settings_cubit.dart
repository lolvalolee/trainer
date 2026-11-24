import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/settings_repository.dart';
import '../../domain/models/app_settings.dart';

part 'settings_state.dart';

/// The theme for the whole app.
///
/// It lives in `CoreModule` as a singleton: if every screen made its own, the
/// switch in settings would change the theme on the settings screen only.
///
/// It subscribes to the repository instead of updating the state by hand after
/// every write: then there is one source of truth — the storage — and any
/// change, wherever it came from, reaches the UI.
class SettingsCubit extends Cubit<SettingsState> {
  SettingsCubit({required SettingsRepository repository})
      : _repository = repository,
        super(SettingsState(repository.current)) {
    _subscription = _repository.changes.listen(
      (settings) => emit(SettingsState(settings)),
    );
  }

  final SettingsRepository _repository;
  late final StreamSubscription<AppSettings> _subscription;

  Future<void> toggleDarkMode() =>
      _repository.setDarkMode(!state.settings.darkMode);

  /// The subscription must be closed, otherwise the cubit stays alive in memory
  /// together with the repository it listens to.
  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
