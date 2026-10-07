part of 'habit_detail_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class HabitDetailState extends Equatable {
  const HabitDetailState();

  @override
  List<Object?> get props => const [];
}

class HabitDetailLoading extends HabitDetailState {
  const HabitDetailLoading();
}

class HabitDetailReady extends HabitDetailState {
  const HabitDetailReady(this.habit);

  final Habit habit;

  @override
  List<Object?> get props => [habit];
}

class HabitDetailFailed extends HabitDetailState {
  const HabitDetailFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
