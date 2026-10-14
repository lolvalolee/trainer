import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/regular_event_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../domain/models/tag.dart';
import '../../../../utils/timezone_iso.dart';

part 'regular_events_state.dart';

/// Стан списку регулярних подій.
///
/// Тягне список із репозиторію, уміє створювати події, а теги (для форми)
/// вантажить окремо — вони не залежать від списку.
class RegularEventsCubit extends Cubit<RegularEventsState> {
  RegularEventsCubit({required RegularEventRepository repository})
      : _repository = repository,
        super(const RegularEventsLoading());

  final RegularEventRepository _repository;

  Future<void> load() async {
    emit(const RegularEventsLoading());
    try {
      final events = await _repository.fetchEvents();
      if (isClosed) return;
      emit(RegularEventsReady(events));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(RegularEventsFailed(e.message));
    }
  }

  /// Завантажує всі теги. Помилку ковтаємо — форма лишиться без підказок,
  /// але користувач усе одно може вписати тег вручну.
  Future<List<Tag>> loadTags() async {
    try {
      return await _repository.fetchTags();
    } on AuthApiException {
      return const [];
    } on StateError {
      return const [];
    }
  }

  /// Створює регулярну подію і перечитує список. Повертає `true` при успіху.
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
    await load();
    return true;
  }

  /// Запускає регулярну подію [event] і перечитує список.
  ///
  /// `title` — повна копія назви події (`value` + `keys`), як того чекає
  /// сервер. `start` формуємо з поточного часу за зоною профілю [timezone]
  /// (той самий формат, що й в інших datetime-полях). Повертає `true` при
  /// успіху.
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
    await load();
    return true;
  }

  /// Завершує регулярну подію [id] і перечитує список. `true` при успіху.
  ///
  /// `end` формуємо з поточного часу за зоною профілю [timezone].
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
    await load();
    return true;
  }
}
