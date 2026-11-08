part of 'conditions_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class ConditionsState extends Equatable {
  const ConditionsState();

  @override
  List<Object?> get props => const [];
}

class ConditionsLoading extends ConditionsState {
  const ConditionsLoading();
}

class ConditionsReady extends ConditionsState {
  const ConditionsReady(this.conditions, {this.error});

  final List<Condition> conditions;

  /// Текст останньої невдалої дії (видалення). Екран показує його один раз
  /// через [ConditionsCubit.takeError]. `null` — помилок немає.
  final String? error;

  ConditionsReady withError(String? error) =>
      ConditionsReady(conditions, error: error);

  @override
  List<Object?> get props => [conditions, error];
}

class ConditionsFailed extends ConditionsState {
  const ConditionsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
