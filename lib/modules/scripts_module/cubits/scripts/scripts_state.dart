part of 'scripts_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class ScriptsState extends Equatable {
  const ScriptsState();

  @override
  List<Object?> get props => const [];
}

class ScriptsLoading extends ScriptsState {
  const ScriptsLoading();
}

class ScriptsReady extends ScriptsState {
  const ScriptsReady(this.scripts);

  final List<Script> scripts;

  @override
  List<Object?> get props => [scripts];
}

class ScriptsFailed extends ScriptsState {
  const ScriptsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
