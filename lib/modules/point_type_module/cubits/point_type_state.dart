part of 'point_type_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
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

  /// Текст останньої невдалої дії (створення, видалення). Екран показує його
  /// один раз через [PointTypeCubit.takeError]. `null` — помилок немає.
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
