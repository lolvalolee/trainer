part of 'habit_detail_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class HabitDetailState extends Equatable {
  const HabitDetailState();

  @override
  List<Object?> get props => const [];
}

class HabitDetailLoading extends HabitDetailState {
  const HabitDetailLoading();
}

class HabitDetailReady extends HabitDetailState {
  const HabitDetailReady(
    this.habit, {
    this.conditions = const HabitConditionsLoading(),
  });

  final Habit habit;

  /// The state of the conditions tab — separate from the habit itself, so a
  /// conditions loading error does not hide the whole screen.
  final HabitConditionsState conditions;

  HabitDetailReady copyWith({HabitConditionsState? conditions}) =>
      HabitDetailReady(habit, conditions: conditions ?? this.conditions);

  @override
  List<Object?> get props => [habit, conditions];
}

class HabitDetailFailed extends HabitDetailState {
  const HabitDetailFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// The state of the condition list on the conditions tab.
///
/// `sealed` like every other state: the compiler makes sure a `switch` in the UI
/// handles all of it.
sealed class HabitConditionsState extends Equatable {
  const HabitConditionsState();

  @override
  List<Object?> get props => const [];
}

class HabitConditionsLoading extends HabitConditionsState {
  const HabitConditionsLoading();
}

class HabitConditionsReady extends HabitConditionsState {
  const HabitConditionsReady(this.conditions);

  final List<Condition> conditions;

  @override
  List<Object?> get props => [conditions];
}

class HabitConditionsFailed extends HabitConditionsState {
  const HabitConditionsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
