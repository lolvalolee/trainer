part of 'splash_cubit.dart';

/// `sealed` — the compiler itself checks that a `switch` over the state covers
/// every variant. Add a new state and forget to draw it — it will not compile.
sealed class SplashState extends Equatable {
  const SplashState();

  @override
  List<Object?> get props => const [];
}

class SplashLoading extends SplashState {
  const SplashLoading();
}

class SplashReady extends SplashState {
  const SplashReady({required this.isLoggedIn});

  final bool isLoggedIn;
}

