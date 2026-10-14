part of 'habit_detail_cubit.dart';

/// `sealed` — компілятор простежить, щоб `switch` обробив усі стани.
sealed class HabitDetailState extends Equatable {
  const HabitDetailState();

  @override
  List<Object?> get props => const [];
}

class HabitDetailLoading extends HabitDetailState {
  const HabitDetailLoading();
}

class HabitDetailReady extends HabitDetailState {
  const HabitDetailReady(
    this.habit, {
    this.conditions = const HabitConditionsLoading(),
  });

  final Habit habit;

  /// Стан умов таба «Умови» — окремо від самої привычки, щоб помилка
  /// завантаження умов не ховала весь екран.
  final HabitConditionsState conditions;

  HabitDetailReady copyWith({HabitConditionsState? conditions}) =>
      HabitDetailReady(habit, conditions: conditions ?? this.conditions);

  @override
  List<Object?> get props => [habit, conditions];
}

class HabitDetailFailed extends HabitDetailState {
  const HabitDetailFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// Стан списку умов у табі «Умови».
///
/// `sealed` — той самий підхід, що й для інших станів: компілятор стежить,
/// щоб `switch` у UI обробив усе.
sealed class HabitConditionsState extends Equatable {
  const HabitConditionsState();

  @override
  List<Object?> get props => const [];
}

class HabitConditionsLoading extends HabitConditionsState {
  const HabitConditionsLoading();
}

class HabitConditionsReady extends HabitConditionsState {
  const HabitConditionsReady(this.conditions);

  final List<Condition> conditions;

  @override
  List<Object?> get props => [conditions];
}

class HabitConditionsFailed extends HabitConditionsState {
  const HabitConditionsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
