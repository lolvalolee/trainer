part of 'point_type_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class PointTypeState extends Equatable {
  const PointTypeState();

  @override
  List<Object?> get props => const [];
}

class PointTypeLoading extends PointTypeState {
  const PointTypeLoading();
}

class PointTypeReady extends PointTypeState {
  const PointTypeReady(this.pointTypes, {this.error});

  final List<PointType> pointTypes;

  /// The last failed action's text (creating, deleting). The screen shows it
  /// once through [PointTypeCubit.takeError]. `null` means no errors.
  final String? error;

  PointTypeReady withError(String? error) =>
      PointTypeReady(pointTypes, error: error);

  @override
  List<Object?> get props => [pointTypes, error];
}

class PointTypeFailed extends PointTypeState {
  const PointTypeFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
