import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/user_exercise_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/user_exercise.dart';

part 'exercises_state.dart';

/// Стан списку вправ.
///
/// Не зберігає нічого зайвого: лише тягне список із репозиторію й перекладає
/// результат у стан. Ту саму схему потім повторять інші списки.
class ExercisesCubit extends Cubit<ExercisesState> {
  ExercisesCubit({
    required UserExerciseRepository repository,
  })  : _repository = repository,
        super(const ExercisesLoading());

  final UserExerciseRepository _repository;

  Future<void> load() async {
    emit(const ExercisesLoading());
    await _fetch(showLoading: true);
  }

  /// Тихо перечитує список: без [ExercisesLoading] і без [ExercisesFailed].
  ///
  /// Кубіт — singleton, тож при повторному відкритті екрана у стані вже є
  /// список: показуємо його й підміняємо свіжим, коли прийде відповідь.
  /// Помилку не показуємо — краще лишити старі дані.
  Future<void> refresh() => _fetch(showLoading: false);

  /// Спільний запит для [load] і [refresh].
  Future<void> _fetch({required bool showLoading}) async {
    if (showLoading) emit(const ExercisesLoading());
    try {
      final exercises = await _repository.fetchExercises();
      if (isClosed) return;
      emit(ExercisesReady(exercises));
    } on AuthApiException catch (e) {
      if (!isClosed && showLoading) emit(ExercisesFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed && showLoading) emit(ExercisesFailed(e.message));
    }
  }

  /// Створює вправу і перечитує список. Повертає `true` при успіху.
  ///
  /// [value] — назва (за потреби вже зашифрована), [keys] — назви вибраних
  /// ключів (порожній список, якщо ключів не вибрано).
  Future<bool> add({
    required String value,
    required List<String> keys,
    required Map<String, dynamic> extraData,
  }) {
    return _mutate(
      () => _repository.createExercise(
        value: value,
        keys: keys,
        extraData: extraData,
      ),
    );
  }

  /// Перейменовує вправу і перечитує список.
  ///
  /// `PUT` — повна заміна, тож імʼя надсилаємо завжди: нове ([value]),
  /// обнулене ([clearName]) або колишнє ([keepName]).
  Future<bool> update({
    required int id,
    String? value,
    List<String>? keys,
    bool clearName = false,
    Map<String, dynamic>? keepName,
    required Map<String, dynamic> extraData,
  }) {
    return _mutate(
      () => _repository.updateExercise(
        id: id,
        value: value,
        keys: keys,
        clearName: clearName,
        keepName: keepName,
        extraData: extraData,
      ),
    );
  }

  /// Видаляє вправу і перечитує список.
  Future<bool> remove(int id) {
    return _mutate(() => _repository.deleteExercise(id: id));
  }

  /// Спільна обгортка для змінних операцій.
  ///
  /// Ловить будь-яку помилку — мережеву ([AuthApiException]) чи відсутність
  /// токена ([StateError]) — щоб назовні завжди повертався `false`, а не
  /// вилітало необроблене виключення (інакше екран «мовчки» нічого не робить).
  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
    } on AuthApiException catch (e) {
      if (!isClosed) emit(ExercisesFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(ExercisesFailed(e.message));
      return false;
    }
    await load();
    return true;
  }
}

