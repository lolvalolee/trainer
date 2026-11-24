import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/regular_event.dart';

part 'regular_events_state.dart';

/// The state of the regular events list.
///
/// It only pulls the list from the repository and turns the result into state.
/// The training form uses it to offer a regular event on its "Event" tab.
class RegularEventsCubit extends Cubit<RegularEventsState> {
  RegularEventsCubit({required RegularEventRepository repository})
      : _repository = repository,
        super(const RegularEventsLoading());

  final RegularEventRepository _repository;

  Future<void> load() async {
    emit(const RegularEventsLoading());
    await _fetch(showLoading: true);
  }

  /// Reloads the list silently: no [RegularEventsLoading], no
  /// [RegularEventsFailed]. The cubit is a singleton, so on reopening the form
  /// the state already holds a list; it is shown and swapped for the fresh
  /// one.
  Future<void> refresh() => _fetch(showLoading: false);

  /// The shared request for [load] and [refresh].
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
}
