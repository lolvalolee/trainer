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

  Future<void> load() async {
    emit(const ScriptsLoading());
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
}
