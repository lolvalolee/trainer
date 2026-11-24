import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/current_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/event.dart';

part 'event_form_state.dart';

/// The state of the event form.
///
/// The form lives apart from the calendar cubit: it needs one event (to edit) or
/// nothing (to create), and it has its own write methods.
class EventFormCubit extends Cubit<EventFormState> {
  EventFormCubit({required CurrentEventRepository repository})
      : _repository = repository,
        super(const EventFormIdle());

  final CurrentEventRepository _repository;

  /// Loads the event [id] for editing.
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

  /// Creates an event. Returns the created one, or `null` on failure (the error
  /// text goes into the state).
  Future<Event?> create({
    /// `null` means the title was cleared; the server receives `"title": null`.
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

  /// Updates the event [id]. Returns the updated one, or `null` on failure.
  ///
  /// `PATCH` is a diff: an untouched field is passed as `null` and is **not** in
  /// the body. `extraData` is always sent (an empty map clears it).
  /// [clearTitle] means the title was cleared on purpose (`"title": null`).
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

  /// The last error text, if any — for the message in the form.
  String? get error {
    final state = this.state;
    return state is EventFormFailed ? state.message : null;
  }
}
