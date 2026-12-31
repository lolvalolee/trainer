import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/content_type_repository.dart';
import '../../data/services/auth_api.dart';
import '../../domain/models/auth_session.dart';
import '../../domain/models/user.dart';

part 'auth_state.dart';

/// The auth state for the whole app.
///
/// It lives in `CoreModule` as a singleton: the splash screen, the login screen
/// and the dashboard all see the same state. It subscribes to the repository, so
/// the single source of truth is the storage rather than the cubit's fields.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    required AuthRepository repository,
    required ContentTypeRepository contentTypes,
  })  : _repository = repository,
        _contentTypes = contentTypes,
        super(AuthState(repository.current)) {
    _subscription = _repository.changes.listen(
      (session) => emit(state.copyWith(session: session, clearError: true)),
    );
  }

  final AuthRepository _repository;
  final ContentTypeRepository _contentTypes;
  late final StreamSubscription<AuthSession> _subscription;

  /// The server base address — so a screen can build the full profile image
  /// URL.
  String get baseUrl => _repository.baseUrl;

  /// `true` when the server dropped the session (a token rejection) rather than
  /// the user signing out. `App` uses the flag to decide between the
  /// "session expired" screen and the login form.
  bool get sessionExpired => _repository.sessionExpired;

  /// Reads the stored tokens. Called by the splash screen.
  Future<void> load() => _repository.load();

  /// Signs in. Returns `true` on success, so the screen knows where to go next.
  ///
  /// After a successful sign-in the profile is pulled right away, so the
  /// dashboard already has data. When the profile fails to load, the sign-in
  /// still counts as successful: the token is there and the profile can be
  /// fetched by a separate call.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    emit(state.copyWith(busy: true, clearError: true));
    try {
      await _repository.signIn(email: email, password: password);
      if (isClosed) return false;
      emit(state.copyWith(busy: false, clearError: true));
    } on AuthApiException catch (e) {
      if (!isClosed) {
        emit(state.copyWith(busy: false, error: e.message));
      }
      return false;
    }

    await loadProfile();
    // The content type reference is shared by the app — it is kept ready right
    // after signing in (for an already signed-in user the splash does it at
    // start).
    await _loadContentTypes();
    return true;
  }

  /// Pulls the content type reference without breaking the sign-in on failure:
  /// without it the app works, only comment binding will not.
  Future<void> _loadContentTypes() async {
    try {
      await _contentTypes.load();
    } catch (_) {
      // Ignored — the reference is not critical for signing in.
    }
  }

  /// Loads the user profile and puts it into the state.
  ///
  /// The state is marked `busy` while the request runs, and the error text is
  /// stored when the server refuses. Nothing is thrown further — the error is
  /// part of the state.
  Future<void> loadProfile() async {
    emit(state.copyWith(busy: true, clearError: true));
    try {
      final user = await _repository.loadProfile();
      if (isClosed) return;
      emit(state.copyWith(busy: false, user: user, clearError: true));
    } on AuthApiException catch (e) {
      if (!isClosed) {
        emit(state.copyWith(busy: false, error: e.message));
      }
    } on StateError catch (e) {
      if (!isClosed) {
        emit(state.copyWith(busy: false, error: e.message));
      }
    }
  }

  /// Updates the profile and puts the fresh model into the state. `true` on
  /// success.
  Future<bool> updateProfile({
    String? firstName,
    String? lastName,
    String? telegramNickname,
    String? nickname,
    String? timezone,
    String? language,
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    emit(state.copyWith(busy: true, clearError: true));
    try {
      final user = await _repository.updateProfile(
        firstName: firstName,
        lastName: lastName,
        telegramNickname: telegramNickname,
        nickname: nickname,
        timezone: timezone,
        language: language,
        imageBytes: imageBytes,
        imageFilename: imageFilename,
      );
      if (isClosed) return false;
      emit(state.copyWith(busy: false, user: user, clearError: true));
      return true;
    } on AuthApiException catch (e) {
      if (!isClosed) emit(state.copyWith(busy: false, error: e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(state.copyWith(busy: false, error: e.message));
      return false;
    }
  }

  Future<void> signOut() => _repository.signOut();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}

