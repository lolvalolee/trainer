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

/// Стан списку регулярних подій.
///
/// Тягне список із репозиторію, уміє створювати події, а теги (для форми)
/// вантажить окремо — вони не залежать від списку.
///
/// Також слухає [UserSocketCubit]: коли канал повідомляє про зміни обʼєктів
/// типу [RegularEvent.verboseName], список оновлюється на місці (upsert), без
/// повторного запиту до сервера.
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

  /// Тихо перечитує список: без [RegularEventsLoading] і без [RegularEventsFailed].
  ///
  /// Потрібен при повторному відкритті екрана: кубіт — singleton, тож у стані
  /// уже лежить попередня копія. Показуємо її одразу, а свіжу підміняємо, коли
  /// прийде відповідь. Помилку не показуємо: на екрані вже є дані, і замість
  /// них краще лишити старі.
  Future<void> refresh() => _fetch(showLoading: false);

  /// Спільний запит для [load] і [refresh].
  ///
  /// При `showLoading == false` помилка не змінює стан, а лише логується:
  /// старий список лишається на екрані.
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

  /// Створює регулярну подію. Повертає `true` при успіху.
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
    // Список не перечитуємо: сервер розішле зміну по WebSocket, і
    // `_onSocketMessage` доллє обʼєкт у поточний стан (upsert).
    return true;
  }

  /// Оновлює регулярну подію [id]. Повертає `true` при успіху.
  ///
  /// `PATCH` — диф: [value]/[keys] `null` = назву не чіпали (поля немає в
  /// тілі), [clearName] = назву свідомо очищено (`"name": null`).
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

  /// Видаляє регулярну подію [id]. `true` при успіху.
  ///
  /// Список не перечитуємо: сервер розішле зміну по WebSocket. Але одразу
  /// прибираємо подію локально, щоб інтерфейс реагував без затримки.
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

  /// Запускає регулярну подію [event]. `true` при успіху.
  ///
  /// `title` — повна копія назви події (`value` + `keys`), як того чекає
  /// сервер. `start` формуємо з поточного часу за зоною профілю [timezone]
  /// (той самий формат, що й в інших datetime-полях).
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
    // Стан оновить WebSocket-повідомлення, а не повторний запит списку.
    return true;
  }

  /// Завершує регулярну подію [id]. `true` при успіху.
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
    // Стан оновить WebSocket-повідомлення, а не повторний запит списку.
    return true;
  }

  /// Реагує на повідомлення каналу: якщо це зміни регулярних подій — робимо
  /// upsert у поточний список. Інші `objectType` ігноруємо.
  void _onSocketMessage(UserSocketMessage message) {
    if (message.objectType != RegularEvent.verboseName) return;

    final incoming = [
      for (final item in message.data)
        if (asMap(item) case final map?) RegularEvent.fromJson(map),
    ];
    if (incoming.isEmpty) return;

    // Оновлюємо лише коли список уже показано: інакше немає сенсу — `load()`
    // однаково принесе свіжі дані. Поки стан інший (`loading`/`failed`) — нічого.
    final state = this.state;
    if (state is! RegularEventsReady) return;
    if (isClosed) return;

    emit(RegularEventsReady(_upsert(state.events, incoming)));
  }

  /// Зливає [incoming] у [current] за `id`: наявні замінює, відсутні додає.
  /// Обʼєкти, яких немає в [incoming], лишаються як були.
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
