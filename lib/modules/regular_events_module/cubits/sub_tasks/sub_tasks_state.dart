part of 'sub_tasks_cubit.dart';

/// The state of the sub-tasks tab.
///
/// `Failed` means there is nothing to show (the first load failed). An action
/// error after a ready list lives in [SubTasksReady.error] — the list does not
/// disappear because of it.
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

  /// The regular event's sub-tasks in the order the server returned them.
  final List<SubTask> items;

  /// The last action's error (creating, updating, deleting); `null` means all
  /// went well. Taken once by the screen (`takeError`).
  final String? error;

  SubTasksReady copyWith({
    List<SubTask>? items,
    String? error,
  }) =>
      SubTasksReady(items ?? this.items, error: error);

  @override
  List<Object?> get props => [items, error];
}
