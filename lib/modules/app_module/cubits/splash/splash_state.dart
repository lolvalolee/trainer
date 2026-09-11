part of 'splash_cubit.dart';

/// `sealed` — компілятор сам простежить, щоб `switch` по стану обробив усі
/// варіанти. Додаси новий стан і забудеш його намалювати — не збереться.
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

