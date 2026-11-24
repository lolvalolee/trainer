part of 'scripts_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class ScriptsState extends Equatable {
  const ScriptsState();

  @override
  List<Object?> get props => const [];
}

class ScriptsLoading extends ScriptsState {
  const ScriptsLoading();
}

class ScriptsReady extends ScriptsState {
  const ScriptsReady(this.scripts, {this.error});

  final List<Script> scripts;

  /// The text of the last failed action (a run, a delete, a reload). The screen
  /// shows it once through [ScriptsCubit.takeError]. `null` means no errors.
  final String? error;

  ScriptsReady withError(String? error) =>
      ScriptsReady(scripts, error: error);

  @override
  List<Object?> get props => [scripts, error];
}

class ScriptsFailed extends ScriptsState {
  const ScriptsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
