import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/settings_repository.dart';
import '../../domain/models/app_settings.dart';

part 'settings_state.dart';

/// Тема для всього застосунку.
///
/// Живе в `CoreModule` як синглтон: якби кожен екран створював свій, перемикач
/// у налаштуваннях змінював би тему лише на самому екрані налаштувань.
///
/// Підписується на репозиторій, а не оновлює стан «руками» після кожного
/// запису: тоді джерело правди одне — сховище, — і будь-яка зміна, звідки б
/// вона не прийшла, доїде до UI.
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

  /// Підписку треба закрити, інакше кубіт лишиться живим у памʼяті разом із
  /// репозиторієм, на який він підписаний.
  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
