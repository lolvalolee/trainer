import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/sub_task_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/sub_task.dart';

part 'sub_tasks_state.dart';

/// Таб «Подзадачи» регулярної події (`GET /api/subtask/?regular_event=<id>`).
///
/// Свій кубіт, а не поле в `RegularEventDetailCubit`: подзадачи мають власні
/// дії (створити / змінити / видалити), і збій однієї з них не повинен
/// чіпати таби «События» і «Условия».
///
/// Помилки дій живуть у стані ([SubTasksReady]) і видаються один раз через
/// [takeError] — список від цього не пропадає.
class SubTasksCubit extends Cubit<SubTasksState> {
  SubTasksCubit({required SubTaskRepository repository})
      : _repository = repository,
        super(const SubTasksLoading());

  /// Ідентифікатор регулярної події, до якої привʼязані подзадачи.
  ///
  /// Встановлюється першим [load] (або змінюється, якщо екран переїхав на
  /// іншу подію) і використовується діями `create`.
  int _regularEventId = 0;

  /// Отримує останній [load] id — для дій, яким він потрібен.
  int get regularEventId => _regularEventId;

  final SubTaskRepository _repository;

  /// Последняя ошибка создания или изменения — отдаётся один раз.
  String? _error;

  String? takeError() {
    final error = _error;
    _error = null;
    return error;
  }

  /// Завантажує подзадачи регулярної події [regularEventId].
  ///
  /// Повторный вызов (после сохранения, удаления) не сбрасывает список в
  /// `Loading`: старый список остаётся на экране, пока не придёт новый.
  Future<void> load(int regularEventId) async {
    _regularEventId = regularEventId;
    if (state is! SubTasksReady) emit(const SubTasksLoading());

    try {
      final items = await _repository.fetchByRegularEvent(regularEventId);
      if (isClosed) return;
      emit(SubTasksReady(items));
    } on AuthApiException catch (e) {
      if (isClosed) return;
      _emitError(e.message);
    } on StateError catch (e) {
      if (isClosed) return;
      _emitError(e.message);
    } catch (e) {
      // Сбой разбора ответа тоже должен показаться, а не оставить таб в
      // бесконечной загрузке.
      if (isClosed) return;
      _emitError('$e');
    }
  }

  /// Создаёт подзадачу и перечитывает список. `true` — успех.
  Future<bool> create({
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    _error = null;
    try {
      await _repository.create(
        regularEventId: _regularEventId,
        title: title,
        description: description,
        status: status,
      );
    } on AuthApiException catch (e) {
      _error = e.message;
      return false;
    } on StateError catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    }
    await load(_regularEventId);
    return true;
  }

  /// Обновляет подзадачу [pk] (`PUT`, полная замена) и перечитывает список.
  Future<bool> update(
    int pk, {
    required LocalizedValue title,
    LocalizedValue? description,
    required String status,
  }) async {
    _error = null;
    try {
      await _repository.update(
        pk,
        title: title,
        description: description,
        status: status,
      );
    } on AuthApiException catch (e) {
      _error = e.message;
      return false;
    } on StateError catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    }
    await load(_regularEventId);
    return true;
  }

  /// Удаляет подзадачу [pk] и перечитывает список.
  Future<bool> delete(int pk) async {
    _error = null;
    try {
      await _repository.delete(pk);
    } on AuthApiException catch (e) {
      _error = e.message;
      return false;
    } on StateError catch (e) {
      _error = e.message;
      return false;
    } catch (e) {
      _error = '$e';
      return false;
    }
    await load(_regularEventId);
    return true;
  }

  /// Кладёт ошибку в готовый список; в `Loading`/`Failed` — переводит в
  /// `Failed`, потому что показывать больше нечего.
  void _emitError(String message) {
    final current = state;
    if (current is SubTasksReady) {
      emit(current.copyWith(error: message));
    } else {
      emit(SubTasksFailed(message));
    }
  }
}
