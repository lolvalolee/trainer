part of 'habits_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class HabitsState extends Equatable {
  const HabitsState();

  @override
  List<Object?> get props => const [];
}

class HabitsLoading extends HabitsState {
  const HabitsLoading();
}

class HabitsReady extends HabitsState {
  const HabitsReady(this.habits);

  final List<Habit> habits;

  @override
  List<Object?> get props => [habits];
}

class HabitsFailed extends HabitsState {
  const HabitsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
