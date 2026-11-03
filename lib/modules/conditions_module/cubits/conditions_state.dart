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
  const ConditionsReady(this.conditions);

  final List<Condition> conditions;

  @override
  List<Object?> get props => [conditions];
}

class ConditionsFailed extends ConditionsState {
  const ConditionsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
