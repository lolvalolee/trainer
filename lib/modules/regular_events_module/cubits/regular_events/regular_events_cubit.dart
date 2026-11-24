import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../domain/models/tag.dart';
import '../../../../domain/models/user_socket_message.dart';
import '../../../../utils/json.dart';
import '../../../../utils/timezone_iso.dart';
import '../../../core/user_socket_cubit.dart';

part 'regular_events_state.dart';

/// The state of the regular events list.
///
/// Pulls the list from the repository and can create events; tags (for the
/// form) load separately — they do not depend on the list.
///
/// It also listens to [UserSocketCubit]: when the socket reports changes of
/// objects of type [RegularEvent.verboseName], the list is updated in place
/// (upsert), without another request to the server.
class RegularEventsCubit extends Cubit<RegularEventsState> {
  RegularEventsCubit({
    required RegularEventRepository repository,
    UserSocketCubit? userSocket,
  })  : _repository = repository,
        super(const RegularEventsLoading()) {
    _socketSub = userSocket?.itemsChanged.listen(_onSocketMessage);
  }

  final RegularEventRepository _repository;
  StreamSubscription<UserSocketMessage>? _socketSub;

  Future<void> load() async {
    emit(const RegularEventsLoading());
    await _fetch(showLoading: true);
  }

  /// Reloads the list silently: no [RegularEventsLoading], no
  /// [RegularEventsFailed].
  ///
  /// Needed when the screen is opened again: the cubit is a singleton, so the
  /// state already holds the previous copy. It is shown at once and swapped
  /// for the fresh one when the response arrives. The error is not shown: the
  /// screen already has data and keeping the old list is better.
  Future<void> refresh() => _fetch(showLoading: false);

  /// The shared request for [load] and [refresh].
  ///
  /// With `showLoading == false` an error does not change the state: the old
  /// list stays on screen.
  Future<void> _fetch({required bool showLoading}) async {
    if (showLoading) emit(const RegularEventsLoading());
    try {
      final events = await _repository.fetchEvents();
      if (isClosed) return;
      emit(RegularEventsReady(events));
    } on AuthApiException catch (e) {
      if (!isClosed && showLoading) emit(RegularEventsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed && showLoading) emit(RegularEventsFailed(e.message));
    }
  }

  /// Loads all tags. The error is swallowed — the form will have no
  /// suggestions, but the user can still type a tag by hand.
  Future<List<Tag>> loadTags() async {
    try {
      return await _repository.fetchTags();
    } on AuthApiException {
      return const [];
    } on StateError {
      return const [];
    }
  }

  /// Creates a regular event. Returns `true` on success.
  Future<bool> add({
    required String value,
    required List<String> keys,
    required List<String> tags,
    bool? public,
    int? maxDuration,
    bool? durationRequired,
  }) async {
    try {
      await _repository.createEvent(
        value: value,
        keys: keys,
        tags: tags,
        public: public,
        maxDuration: maxDuration,
        durationRequired: durationRequired,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    }
    // The list is not reloaded: the server broadcasts the change over the
    // WebSocket and `_onSocketMessage` merges the object into the state
    // (upsert).
    return true;
  }

  /// Updates the regular event [id]. Returns `true` on success.
  ///
  /// `PATCH` is a diff: [value]/[keys] `null` means the name was not touched
  /// (no field in the body), [clearName] means it was cleared on purpose
  /// (`"name": null`).
  Future<bool> update({
    required int id,
    String? value,
    List<String>? keys,
    bool clearName = false,
    required List<String> tags,
    bool? public,
  }) async {
    try {
      await _repository.updateEvent(
        id: id,
        value: value,
        keys: keys,
        clearName: clearName,
        tags: tags,
        public: public,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    }
    return true;
  }

  /// Deletes the regular event [id]. `true` on success.
  ///
  /// The list is not reloaded: the server broadcasts the change over the
  /// WebSocket. But the event is removed locally right away so the UI reacts
  /// without delay.
  Future<bool> delete(int id) async {
    try {
      await _repository.deleteEvent(id);
    } on AuthApiException catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    }
    final state = this.state;
    if (state is RegularEventsReady && !isClosed) {
      emit(
        RegularEventsReady([
          for (final event in state.events)
            if (event.id != id) event,
        ]),
      );
    }
    return true;
  }

  /// Starts the regular event [event]. `true` on success.
  ///
  /// `title` is a full copy of the event name (`value` + `keys`), as the
  /// server expects. `start` is built from the current time in the profile
  /// timezone [timezone] (the same format as other datetime fields).
  Future<bool> start({
    required RegularEvent event,
    String? timezone,
  }) async {
    try {
      await _repository.startEvent(
        id: event.id,
        title: event.name.value,
        titleKeys: event.name.keys ?? const [],
        start: toIsoWithTimezone(DateTime.now(), timezone),
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    }
    // The WebSocket message updates the state, not another list request.
    return true;
  }

  /// Ends the regular event [id]. `true` on success.
  ///
  /// `end` is built from the current time in the profile timezone [timezone].
  Future<bool> end({required int id, String? timezone}) async {
    try {
      await _repository.endEvent(
        id: id,
        end: toIsoWithTimezone(DateTime.now(), timezone),
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
      return false;
    }
    // The WebSocket message updates the state, not another list request.
    return true;
  }

  /// Handles a socket message: if it carries regular event changes, upsert
  /// them into the current list. Other `objectType`s are ignored.
  void _onSocketMessage(UserSocketMessage message) {
    if (message.objectType != RegularEvent.verboseName) return;

    final incoming = [
      for (final item in message.data)
        if (asMap(item) case final map?) RegularEvent.fromJson(map),
    ];
    if (incoming.isEmpty) return;

    // Update only once the list is on screen: otherwise it makes no sense —
    // `load()` brings fresh data anyway. While the state is anything else
    // (`loading`/`failed`) we do nothing.
    final state = this.state;
    if (state is! RegularEventsReady) return;
    if (isClosed) return;

    emit(RegularEventsReady(_upsert(state.events, incoming)));
  }

  /// Merges [incoming] into [current] by `id`: existing are replaced, missing
  /// are added. Objects absent from [incoming] stay as they were.
  List<RegularEvent> _upsert(
    List<RegularEvent> current,
    List<RegularEvent> incoming,
  ) {
    final byId = {for (final event in current) event.id: event};
    for (final event in incoming) {
      byId[event.id] = event;
    }
    return byId.values.toList();
  }

  @override
  Future<void> close() async {
    await _socketSub?.cancel();
    return super.close();
  }
}
