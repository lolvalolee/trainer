import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/frontend_build_repository.dart';
import '../../../data/services/auth_api.dart';

part 'builds_state.dart';

/// The state of the builds screen.
///
/// There is no resource for the build list yet, so the list is always empty —
/// the screen is the entry point for starting a build.
class BuildsCubit extends Cubit<BuildsState> {
  BuildsCubit({required FrontendBuildRepository repository})
      : _repository = repository,
        super(const BuildsReady());

  final FrontendBuildRepository _repository;

  /// Starts the frontend fork build. `true` when the server accepted it.
  ///
  /// The error text of the last failed start — taken once.
  String? _error;

  String? takeError() {
    final error = _error;
    _error = null;
    return error;
  }

  Future<bool> startBuild() async {
    try {
      await _repository.startBuild();
      return true;
    } on AuthApiException catch (e) {
      _error = e.message;
      return false;
    } on StateError catch (e) {
      _error = e.message;
      return false;
    }
  }
}
