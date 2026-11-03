import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/current_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/event.dart';

part 'event_form_state.dart';

/// Стан форми события.
///
/// Форма живе окремо від кубіта календаря: їй потрібне одне событие (для
/// редагування) або нічого (для створення), і свої методи запису.
class EventFormCubit extends Cubit<EventFormState> {
  EventFormCubit({required CurrentEventRepository repository})
      : _repository = repository,
        super(const EventFormIdle());

  final CurrentEventRepository _repository;

  /// Довантажує событие [id] для редагування.
  Future<void> load(int id) async {
    emit(const EventFormLoading());
    try {
      final event = await _repository.fetchEvent(id);
      if (isClosed) return;
      emit(EventFormReady(event));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(EventFormFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(EventFormFailed(e.message));
    }
  }

  /// Створює событие. Повертає створене або `null` при помилці
  /// (текст помилки лягає в стан).
  Future<Event?> create({
    /// `null` — назву очищено; на сервер іде `"title": null`.
    required Map<String, dynamic>? title,
    required String start,
    String? end,
    int? regularEvent,
    Map<String, dynamic> extraData = const {},
  }) async {
    try {
      return await _repository.createEvent(
        title: title,
        start: start,
        end: end,
        regularEvent: regularEvent,
        extraData: extraData,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(EventFormFailed(e.message));
      return null;
    } on StateError catch (e) {
      if (!isClosed) emit(EventFormFailed(e.message));
      return null;
    }
  }

  /// Оновлює событие [id]. Повертає оновлене або `null` при помилці.
  ///
  /// `PATCH` — це диф: поля, які не чіпали, передаємо `null` і вони **не
  /// входять** у тіло. `extraData` шлемо завжди (порожній словник =
  /// очистити). [clearTitle] — назву свідомо очищено (`"title": null`).
  Future<Event?> update({
    required int id,
    Map<String, dynamic>? title,
    bool clearTitle = false,
    String? start,
    String? end,
    int? regularEvent,
    required Map<String, dynamic> extraData,
  }) async {
    try {
      return await _repository.updateEvent(
        id: id,
        title: title,
        clearTitle: clearTitle,
        start: start,
        end: end,
        regularEvent: regularEvent,
        extraData: extraData,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(EventFormFailed(e.message));
      return null;
    } on StateError catch (e) {
      if (!isClosed) emit(EventFormFailed(e.message));
      return null;
    }
  }

  /// Текст последней ошибки (если была) — для сообщения в форме.
  String? get error {
    final state = this.state;
    return state is EventFormFailed ? state.message : null;
  }
}
