import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/content_type_repository.dart';
import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../data/repositories/settings_repository.dart';
import '../../../../resources/constants.dart';
import '../../../core/auth_cubit.dart';

part 'splash_state.dart';

/// What has to be ready before the first screen.
///
/// Only app-level initialisation belongs here — settings, authorisation, the key
/// vault, remote config. A particular screen's data is loaded by that screen's
/// cubit; otherwise the splash turns into a dump of every request over time.
class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    required SettingsRepository settings,
    required AuthCubit auth,
    required KeyVaultRepository keyVault,
    required ContentTypeRepository contentTypes,
  })  : _settings = settings,
        _auth = auth,
        _keyVault = keyVault,
        _contentTypes = contentTypes,
        super(const SplashLoading());

  final SettingsRepository _settings;
  final AuthCubit _auth;
  final KeyVaultRepository _keyVault;
  final ContentTypeRepository _contentTypes;

  Future<void> initialise() async {
    // Everything starts at once: the pause is not added to the loading, it only
    // sets a lower bound, so the logo does not flash for 40 ms.
    await Future.wait([
      _settings.load(),
      _auth.load(),
      _keyVault.load(),
      Future<void>.delayed(splashMinimumDuration),
    ]);

    // The profile is loaded at start-up (not in a particular screen): the whole
    // session depends on it — the timezone, the language, the id of the socket
    // channel. Signed-in users only: without a token the request fails.
    await _loadProfile();

    // The content type directory is needed app-wide, so it is loaded here
    // rather than lazily in a screen. Signed-in users only: without a token the
    // request fails, and after signing in the profile rebuilds the session
    // anyway (see `AuthCubit`).
    await _loadContentTypes();

    // The screen may be gone by now. Emitting into a closed cubit throws.
    if (isClosed) return;
    emit(SplashReady(isLoggedIn: _auth.state.isLoggedIn));
  }

  /// Loads the user's profile after the tokens have been restored.
  ///
  /// The error is swallowed: without a profile the app shows the login screen,
  /// and the socket cubit can retry the request (see `UserSocketCubit`).
  Future<void> _loadProfile() async {
    if (!_auth.state.isLoggedIn) return;
    try {
      await _auth.loadProfile();
    } catch (_) {
      // Ignored — the profile is not critical for the splash to finish.
    }
  }

  /// Pulls the content type directory without failing the start-up.
  ///
  /// The error is swallowed on purpose: the app works without the directory
  /// (linking comments simply does not happen), while a splash crash would block
  /// everything.
  Future<void> _loadContentTypes() async {
    if (!_auth.state.isLoggedIn) return;
    try {
      await _contentTypes.load();
    } catch (_) {
      // Ignored — the directory is not critical to entering the app.
    }
  }
}

