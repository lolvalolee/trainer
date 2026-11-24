part of 'exercises_cubit.dart';

/// `sealed` — the compiler makes sure a `switch` handles every state.
sealed class ExercisesState extends Equatable {
  const ExercisesState();

  @override
  List<Object?> get props => const [];
}

class ExercisesLoading extends ExercisesState {
  const ExercisesLoading();
}

class ExercisesReady extends ExercisesState {
  const ExercisesReady(this.exercises);

  final List<UserExercise> exercises;

  @override
  List<Object?> get props => [exercises];
}

class ExercisesFailed extends ExercisesState {
  const ExercisesFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
