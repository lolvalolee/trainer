part of 'builds_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class BuildsState extends Equatable {
  const BuildsState();

  @override
  List<Object?> get props => const [];
}

/// The build list. There is no resource yet, so it is always empty.
class BuildsReady extends BuildsState {
  const BuildsReady();
}
