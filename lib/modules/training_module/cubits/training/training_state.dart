part of 'training_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class TrainingState extends Equatable {
  const TrainingState();

  @override
  List<Object?> get props => const [];
}

class TrainingLoading extends TrainingState {
  const TrainingLoading();
}

class TrainingReady extends TrainingState {
  const TrainingReady(this.trainings);

  final List<Training> trainings;

  @override
  List<Object?> get props => [trainings];
}

class TrainingFailed extends TrainingState {
  const TrainingFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
