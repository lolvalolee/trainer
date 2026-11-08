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
  const ScriptsReady(this.scripts, {this.error});

  final List<Script> scripts;

  /// Текст останньої невдалої дії (запуск, видалення, перечитування).
  /// Екран показує його один раз через [ScriptsCubit.takeError].
  /// `null` — помилок немає.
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
