import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/regular_event.dart';

part 'regular_events_state.dart';

/// Стан списку регулярних подій.
///
/// Лише тягне список із репозиторію й перекладає результат у стан. Потрібен
/// формі тренування, щоб дати вибір регулярної події в табі «Подія».
class RegularEventsCubit extends Cubit<RegularEventsState> {
  RegularEventsCubit({required RegularEventRepository repository})
      : _repository = repository,
        super(const RegularEventsLoading());

  final RegularEventRepository _repository;

  Future<void> load() async {
    emit(const RegularEventsLoading());
    await _fetch(showLoading: true);
  }

  /// Тихо перечитує список: без [RegularEventsLoading] і без
  /// [RegularEventsFailed]. Кубіт — singleton, тож при повторному відкритті
  /// форми у стані вже є список; показуємо його й підміняємо свіжим.
  Future<void> refresh() => _fetch(showLoading: false);

  /// Спільний запит для [load] і [refresh].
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
