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

/// The state of the regular event details screen.
///
/// The cubit pulls two independent sources:
/// - the **events** of this regular event
///   (`GET /api/event/?regular_event=<id>`);
/// - the **conditions** (`GET /api/condition/` filtered by `object_id` +
///   `content_type`, as for habits).
///
/// The tabs show immediately; each source has its own error state, so a failure
/// of one does not hide the other.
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

  /// Loads both sources for the regular event [id].
  Future<void> load(int id) async {
    emit(const RegularEventDetailReady());
    await Future.wait([loadEvents(id), loadConditions(id)]);
  }

  /// Pulls the events linked to the regular event [id].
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
      // Other errors (a response parse, for example) are shown as the tab's
      // error rather than left in an endless loading.
      if (!isClosed) _emit(current.copyWith(eventsError: '$e'));
    }
  }

  /// Pulls the conditions of the regular event [id]. The `content_type` comes
  /// from the shared reference by [RegularEvent.verboseName].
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
      // Any other error (a response parse failure, for example) must not leave
      // the tab loading forever — the error state is shown.
      if (!isClosed) _emitConditions(RegularEventConditionsFailed('$e'));
    }
  }

  /// The last condition creation error — the text the form will show.
  ///
  /// Taken once ([takeConditionError]): the form takes it after a `false` and
  /// shows the server's phrase, inventing no wording of its own.
  String? _conditionError;

  String? takeConditionError() {
    final error = _conditionError;
    _conditionError = null;
    return error;
  }

  /// Creates a condition for the regular event [id] and reloads the list.
  ///
  /// The section (`SECTION_EVENT_REGULAR`) is supplied by the repository; the
  /// `content_type` comes from the shared reference by
  /// [RegularEvent.verboseName]. Returns `true` on success.
  Future<bool> createCondition({
    required int id,
    required String caseValue,
    required String action,
    Map<String, dynamic>? extraData,
  }) async {
    final contentType = _contentTypes.idByName(RegularEvent.verboseName);
    if (contentType == null) {
      _conditionError = 'The server returned no regular event content type';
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

  /// Emits the new state when the screen is still alive.
  void _emit(RegularEventDetailReady next) {
    if (state is RegularEventDetailReady) emit(next);
  }

  /// Puts the conditions state into the current `RegularEventDetailReady`.
  void _emitConditions(RegularEventConditionsState conditions) {
    final current = state;
    if (current is RegularEventDetailReady) {
      emit(current.copyWith(conditions: conditions));
    }
  }
}
