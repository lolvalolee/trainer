import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/content_type_repository.dart';
import '../../../../data/repositories/current_event_repository.dart';
import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/event.dart';
import '../../../../domain/models/regular_event.dart';

part 'regular_event_detail_state.dart';

/// Стан екрана деталей регулярної події.
///
/// Кубіт тягне два незалежні джерела:
/// - **події** цієї регулярної події (`GET /api/event/?regular_event=<id>`);
/// - **умови** (`GET /api/condition/` з фільтром за `object_id` +
///   `content_type`, як у привычок).
///
/// Таби показуються одразу; кожне джерело має власний стан помилки, щоб збій
/// одного не ховав інший.
class RegularEventDetailCubit extends Cubit<RegularEventDetailState> {
  RegularEventDetailCubit({
    required RegularEventRepository repository,
    required CurrentEventRepository events,
    required ContentTypeRepository contentTypes,
  })  : _repository = repository,
        _events = events,
        _contentTypes = contentTypes,
        super(const RegularEventDetailLoading());

  final RegularEventRepository _repository;
  final CurrentEventRepository _events;
  final ContentTypeRepository _contentTypes;

  /// Завантажує обидва джерела для регулярної події [id].
  Future<void> load(int id) async {
    emit(const RegularEventDetailReady());
    await Future.wait([loadEvents(id), loadConditions(id)]);
  }

  /// Тягне події, привʼязані до регулярної події [id].
  Future<void> loadEvents(int id) async {
    final current = state;
    if (current is! RegularEventDetailReady) return;
    emit(current.copyWith(eventsError: null));
    try {
      final events = await _events.fetchEventsByRegularEvent(id);
      if (isClosed) return;
      _emit(current.copyWith(events: events));
    } on AuthApiException catch (e) {
      if (!isClosed) _emit(current.copyWith(eventsError: e.message));
    } on StateError catch (e) {
      if (!isClosed) _emit(current.copyWith(eventsError: e.message));
    } catch (e) {
      // Інші помилки (напр. розбір відповіді) показуємо як помилку таба,
      // а не лишаємо в нескінченній загрузці.
      if (!isClosed) _emit(current.copyWith(eventsError: '$e'));
    }
  }

  /// Тягне умови регулярної події [id]. `content_type` беремо зі спільного
  /// довідника за [RegularEvent.verboseName].
  Future<void> loadConditions(int id) async {
    final current = state;
    if (current is! RegularEventDetailReady) return;
    _emit(
      current.copyWith(conditions: const RegularEventConditionsLoading()),
    );

    final contentType = _contentTypes.idByName(RegularEvent.verboseName);
    if (contentType == null) {
      if (!isClosed) {
        _emitConditions(const RegularEventConditionsFailed(''));
      }
      return;
    }

    try {
      final conditions = await _repository.fetchConditions(
        objectId: id,
        contentType: contentType,
      );
      if (isClosed) return;
      _emitConditions(RegularEventConditionsReady(conditions));
    } on AuthApiException catch (e) {
      if (!isClosed) _emitConditions(RegularEventConditionsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) _emitConditions(RegularEventConditionsFailed(e.message));
    } catch (e) {
      // Будь-яка інша помилка (напр. збій розбору відповіді) не має лишати
      // таб у нескінченній загрузці — показуємо стан помилки.
      if (!isClosed) _emitConditions(RegularEventConditionsFailed('$e'));
    }
  }

  /// Последняя ошибка создания условия — текст, который покажет форма.
  ///
  /// Забирается один раз ([takeConditionError]): форма забирает после
  /// `false` и показывает фразу сервера, своих фраз не придумывает.
  String? _conditionError;

  String? takeConditionError() {
    final error = _conditionError;
    _conditionError = null;
    return error;
  }

  /// Створює умову для регулярної події [id] і перечитує список умов.
  ///
  /// Секцію (`SECTION_EVENT_REGULAR`) підставляє репозиторій, `content_type`
  /// беремо зі спільного довідника за [RegularEvent.verboseName].
  /// Повертає `true` при успіху.
  Future<bool> createCondition({
    required int id,
    required String caseValue,
    required String action,
    Map<String, dynamic>? extraData,
  }) async {
    final contentType = _contentTypes.idByName(RegularEvent.verboseName);
    if (contentType == null) {
      _conditionError = 'Сервер не повернув тип контенту регулярної події';
      return false;
    }
    try {
      await _repository.createCondition(
        objectId: id,
        contentType: contentType,
        caseValue: caseValue,
        action: action,
        extraData: extraData,
      );
    } on AuthApiException catch (e) {
      _conditionError = e.message;
      return false;
    } on StateError catch (e) {
      _conditionError = e.message;
      return false;
    } catch (e) {
      _conditionError = '$e';
      return false;
    }
    await loadConditions(id);
    return true;
  }

  /// Кладе новий стан, якщо екран ще на місці.
  void _emit(RegularEventDetailReady next) {
    if (state is RegularEventDetailReady) emit(next);
  }

  /// Кладе стан умов у поточний `RegularEventDetailReady`.
  void _emitConditions(RegularEventConditionsState conditions) {
    final current = state;
    if (current is RegularEventDetailReady) {
      emit(current.copyWith(conditions: conditions));
    }
  }
}
