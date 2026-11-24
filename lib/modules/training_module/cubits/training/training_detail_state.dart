part of 'training_detail_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class TrainingDetailState extends Equatable {
  const TrainingDetailState();

  @override
  List<Object?> get props => const [];
}

class TrainingDetailLoading extends TrainingDetailState {
  const TrainingDetailLoading();
}

class TrainingDetailReady extends TrainingDetailState {
  const TrainingDetailReady(this.training);

  final Training training;

  @override
  List<Object?> get props => [training];
}

class TrainingDetailFailed extends TrainingDetailState {
  const TrainingDetailFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
