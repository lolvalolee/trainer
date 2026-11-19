part of 'sub_tasks_cubit.dart';

/// Стан таба «Подзадачи».
///
/// `Failed` — показывать нічого (перше завантаження не вдалося).
/// Помилка дії після готового списку живе в [SubTasksReady.error] — список
/// від неї не пропадає.
sealed class SubTasksState extends Equatable {
  const SubTasksState();

  @override
  List<Object?> get props => const [];
}

class SubTasksLoading extends SubTasksState {
  const SubTasksLoading();
}

class SubTasksFailed extends SubTasksState {
  const SubTasksFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class SubTasksReady extends SubTasksState {
  const SubTasksReady(this.items, {this.error});

  /// Подзадачи регулярної події в порядку відповіді сервера.
  final List<SubTask> items;

  /// Ошибка последнего действия (создание, изменение, удаление); `null` —
  /// всё прошло. Забирается один раз в экране (`takeError`).
  final String? error;

  SubTasksReady copyWith({
    List<SubTask>? items,
    String? error,
  }) =>
      SubTasksReady(items ?? this.items, error: error);

  @override
  List<Object?> get props => [items, error];
}
