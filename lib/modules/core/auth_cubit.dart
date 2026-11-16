import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/content_type_repository.dart';
import '../../data/services/auth_api.dart';
import '../../domain/models/auth_session.dart';
import '../../domain/models/user.dart';

part 'auth_state.dart';

/// Стан авторизації для всього застосунку.
///
/// Живе в `CoreModule` як синглтон: і заставка, і екран входу, і dashboard
/// мають бачити той самий стан. Підписаний на репозиторій, тож єдине джерело
/// правди — сховище, а не поля кубіта.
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

  /// Базова адреса сервера — щоб екран зібрав повний URL зображення профілю.
  String get baseUrl => _repository.baseUrl;

  /// `true`, если сессию снял сам сервер (отказ по токену), а не пользователь
  /// через выход. `App` по этому флагу решает, вести на экран «сессия
  /// истекла» или на форму входа.
  bool get sessionExpired => _repository.sessionExpired;

  /// Читає збережені токени. Викликається заставкою.
  Future<void> load() => _repository.load();

  /// Вхід. Повертає `true` при успіху, щоб екран знав, куди йти далі.
  ///
  /// Після успішного входу одразу тягне профіль — щоб на dashboard вже були
  /// дані. Якщо профіль не завантажився, вхід усе одно вважається успішним:
  /// токен є, а профіль можна довантажити окремим викликом.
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
    // Довідник типів контенту спільний для застосунку — тримаємо його готовим
    // одразу після входу (на старті для вже залогіненого це робить заставка).
    await _loadContentTypes();
    return true;
  }

  /// Тягне довідник типів контенту, не валячи вхід при невдачі: без нього
  /// застосунок працює, лише привʼязка коментарів не спрацює.
  Future<void> _loadContentTypes() async {
    try {
      await _contentTypes.load();
    } catch (_) {
      // Ігноруємо — довідник не критичний для входу.
    }
  }

  /// Завантажує профіль користувача і кладе його у стан.
  ///
  /// Позначає стан як `busy`, поки триває запит, і пише текст помилки, якщо
  /// сервер відмовив. Не кидає далі — помилка і є частиною стану.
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

  /// Оновлює профіль і кладе свіжу модель у стан. `true` при успіху.
  Future<bool> updateProfile({
    String? firstName,
    String? lastName,
    String? telegramNickname,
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

