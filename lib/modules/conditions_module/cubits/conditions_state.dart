part of 'conditions_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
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

  /// The text of the last failed action (a delete). The screen shows it once
  /// through [ConditionsCubit.takeError]. `null` means no errors.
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
