part of 'main_page_display_cubit.dart';

/// `sealed` — the compiler checks that a `switch` handles every state.
sealed class MainPageDisplayState extends Equatable {
  const MainPageDisplayState();

  @override
  List<Object?> get props => const [];
}

class MainPageDisplayLoading extends MainPageDisplayState {
  const MainPageDisplayLoading();
}

class MainPageDisplayReady extends MainPageDisplayState {
  const MainPageDisplayReady(this.items);

  final List<MainPageDisplayItem> items;

  @override
  List<Object?> get props => [items];
}

class MainPageDisplayFailed extends MainPageDisplayState {
  const MainPageDisplayFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
