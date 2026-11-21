import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/event.dart';
import '../../../../domain/models/habit.dart';
import '../../../../domain/models/main_page_display_item.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/message.dart';
import '../../../../domain/models/note.dart';
import '../../../../domain/models/point_type.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../domain/models/reward.dart';
import '../../../../domain/models/training.dart';
import '../../../../domain/models/user_status.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../core/auth_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../messages_module/cubits/messages/messages_cubit.dart';
import '../../../calendar_module/calendar_routes_config.dart';
import '../../../habits_module/habits_routes_config.dart';
import '../../../regular_events_module/regular_events_routes_config.dart';
import '../../../reward_module/reward_routes_config.dart';
import '../../../training_module/training_routes_config.dart';
import '../../cubits/current_events/current_events_cubit.dart';
import '../../cubits/main_page_display/main_page_display_cubit.dart';

/// Головний екран застосунку.
///
/// Показує закріплене «на головній» (`GET /api/main-page-display/`).
/// Підтримуємо тренування і типи нагород — інші записи пропускаємо
/// (див. модель запису).
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final EncryptionKeysCubit _keys = Modular.get<EncryptionKeysCubit>();
  final MessagesCubit _messages = Modular.get<MessagesCubit>();
  final MainPageDisplayCubit _mainPageDisplay =
      Modular.get<MainPageDisplayCubit>();
  final CurrentEventsCubit _currentEvents = Modular.get<CurrentEventsCubit>();

  @override
  void initState() {
    super.initState();
    // Профіль уже міг бути завантажений після входу — тоді не дублюємо запит.
    if (_auth.state.user == null) _auth.loadProfile();
    // Ключі потрібні іконці в панелі на всіх екранах — вантажимо одразу.
    _keys.load();
    // Непрочитані повідомлення — для бейджа в панелі на всіх екранах.
    _messages.load();
    // Закріплене на головній.
    _mainPageDisplay.load();
    // Поточні событія (що відбуваються зараз).
    _currentEvents.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'dashboard.title'.tr(),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            // Поточні событія — зверху, бо це те, що відбувається зараз.
            BlocBuilder<CurrentEventsCubit, CurrentEventsState>(
              bloc: _currentEvents,
              builder: (context, state) => _currentEventsView(state),
            ),
            // Закріплене «на головній» (тренування).
            BlocBuilder<MainPageDisplayCubit, MainPageDisplayState>(
              bloc: _mainPageDisplay,
              builder: (context, state) => _mainPageDisplayView(state),
            ),
          ],
        ),
      );

  /// Секція поточних событий.
  Widget _currentEventsView(CurrentEventsState state) => switch (state) {
        CurrentEventsLoading() => const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
        // Помилка читання поточних событий не повинна ламати головну —
        // просто ховаємо секцію.
        CurrentEventsFailed() => const SizedBox.shrink(),
        CurrentEventsReady(:final events) =>
          events.isEmpty ? const SizedBox.shrink() : _eventsList(events),
      };

  /// Список карток текущих событий.
  Widget _eventsList(List<Event> events) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'Текущие события',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            for (final event in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _EventCard(
                  title: event.title,
                  isRunning: event.isRunning,
                  canceled: event.canceled,
                  onSettings: () => _openEventActions(event),
                ),
              ),
          ],
        ),
      );

  /// Зона профілю — щоб час `end` пішов із правильним офсетом.
  Future<String?> _resolveTimezone() async {
    if (_auth.state.user == null) {
      await _auth.loadProfile();
    }
    return _auth.state.user?.timezone;
  }

  /// Відкриває модальне вікно дій над событием (по центру екрана).
  Future<void> _openEventActions(Event event) async {
    final action = await showActionsDialog<_EventAction>(
      context,
      actions: const [
        DialogAction(
          label: 'Завершить сейчас',
          icon: Icons.stop_circle_outlined,
          value: _EventAction.endNow,
        ),
        DialogAction(
          label: 'Завершить',
          icon: Icons.event_busy_outlined,
          value: _EventAction.endAt,
        ),
        DialogAction(
          label: 'Удалить',
          icon: Icons.delete_outline,
          destructive: true,
          value: _EventAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _EventAction.endNow:
        await _endNow(event);
      case _EventAction.endAt:
        await _pickEndAndFinish(event);
      case _EventAction.delete:
        await _deleteEvent(event);
    }
  }

  /// Завершує событие поточним часом.
  Future<void> _endNow(Event event) async {
    final timezone = await _resolveTimezone();
    if (!mounted) return;
    final ok = await _currentEvents.endNow(id: event.id, timezone: timezone);
    if (!mounted) return;
    _showResult(ok);
  }

  /// Відкриває вибір часу завершення (предустановка — зараз) і завершує событие.
  Future<void> _pickEndAndFinish(Event event) async {
    final picked = await showDateTimePicker(
      context: context,
      initial: DateTime.now(),
    );
    if (picked == null || !mounted) return;

    final timezone = await _resolveTimezone();
    if (!mounted) return;
    final ok = await _currentEvents.endAt(
      id: event.id,
      end: picked,
      timezone: timezone,
    );
    if (!mounted) return;
    _showResult(ok);
  }

  /// Видаляє событие.
  Future<void> _deleteEvent(Event event) async {
    final ok = await _currentEvents.delete(event.id);
    if (!mounted) return;
    _showResult(ok);
  }

  void _showResult(bool ok) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'Готово' : 'Не вдалося виконати дію'),
      ),
    );
  }

  /// Секція «закріплене на головній» (тренування і типи нагород).
  Widget _mainPageDisplayView(MainPageDisplayState state) => switch (state) {
        MainPageDisplayLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
        MainPageDisplayFailed(:final message) => Center(child: Text(message)),
        MainPageDisplayReady(:final items) => _itemsView(items),
      };

  /// Список карток. Записи, які не вміємо показати, відкидаємо.
  ///
  /// Порядок — як у відповіді сервера: картки різних типів перемішуються в
  /// тому порядку, у якому обʼєкти закріпили. Тип визначає `to<Model>()`
  /// моделі запису, а картка у кожного типу своя.
  Widget _itemsView(List<MainPageDisplayItem> items) {
    final cards = <Widget>[];
    for (final item in items) {
      if (item.toTraining() case final Training training?) {
        cards.add(
          _TrainingCard(title: training.title, id: training.id),
        );
      } else if (item.toPointType() case final PointType pointType?) {
        cards.add(
          _PointTypeCard(pointType: pointType),
        );
      } else if (item.toEvent() case final Event event?) {
        cards.add(
          _TitleCard(
            icon: Icons.event_outlined,
            title: event.title,
            onTap: () => Modular.to.pushNamed(EventEditRoute(event.id).path()),
          ),
        );
      } else if (item.toRegularEvent() case final RegularEvent regularEvent?) {
        cards.add(
          _TitleCard(
            icon: Icons.repeat,
            title: regularEvent.name,
            onTap: () => Modular.to.pushNamed(
              RegularEventDetailRoute(regularEvent.id).path(),
            ),
          ),
        );
      } else if (item.toHabit() case final Habit habit?) {
        cards.add(
          _TitleCard(
            icon: Icons.check_circle_outline,
            title: habit.name,
            onTap: () =>
                Modular.to.pushNamed(HabitDetailRoute(habit.id).path()),
          ),
        );
      } else if (item.toReward() case final Reward reward?) {
        cards.add(
          _TitleCard(
            icon: Icons.emoji_events_outlined,
            title: reward.name,
            onTap: () => Modular.to.pushNamed(
              RewardViewRoute(rewardId: reward.id).path(),
            ),
          ),
        );
      } else if (item.toUserStatus() case final UserStatus userStatus?) {
        // Экрана конкретного статуса нет — только общий список.
        cards.add(
          _TitleCard(
            icon: Icons.badge_outlined,
            title: userStatus.name,
          ),
        );
      } else if (item.toNote() case final Note note?) {
        // Экрана конкретной записки нет — только список и создание.
        cards.add(
          _TitleCard(
            icon: Icons.sticky_note_2_outlined,
            title: note.text,
          ),
        );
      } else if (item.toMessage() case final Message message?) {
        // Экрана одного сообщения нет — только общий список.
        cards.add(
          _TitleCard(icon: Icons.message_outlined, title: message.title),
        );
      }
    }

    if (cards.isEmpty) {
      return Center(child: Text('dashboard.empty'.tr()));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in cards)
          Padding(padding: const EdgeInsets.only(bottom: 10), child: card),
      ],
    );
  }
}

/// Картка одного поточного событія: заголовок, позначка про стан і шестерёнка.
class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.title,
    required this.isRunning,
    required this.canceled,
    required this.onSettings,
  });

  /// Зашифрована назва події; показує себе сама (`DecipheredText`).
  final LocalizedValue title;
  final bool isRunning;
  final bool canceled;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Row(
        children: [
          Icon(
            isRunning ? Icons.play_circle_outline : Icons.event_outlined,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DecipheredText(
              value: title,
              emptyText: 'common.noName'.tr(),
              style: theme.textTheme.bodyMedium?.copyWith(
                // Отменённое событие — приглушённым и зачёркнутым.
                decoration: canceled ? TextDecoration.lineThrough : null,
                color: canceled ? theme.colorScheme.outline : null,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Налаштування',
            onPressed: onSettings,
          ),
        ],
      ),
    );
  }
}

/// Дії над событием із модального вікна.
enum _EventAction { endNow, endAt, delete }

/// Послідовно питає дату й час. Повертає `null`, якщо будь-який крок скасовано.
Future<DateTime?> showDateTimePicker({
  required BuildContext context,
  required DateTime initial,
}) async {
  final date = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );
  if (date == null || !context.mounted) return null;

  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null || !context.mounted) return null;

  return DateTime(
    date.year,
    date.month,
    date.day,
    time.hour,
    time.minute,
  );
}

/// Картка одного тренування: лише заголовок, клік веде на екран деталей.
/// Картка обʼєкта на головній, у якого поки що показуємо лише назву.
///
/// Спільна для всіх типів, окрім тренування і типу нагороди: у них свої
/// картки з додатковими даними. Коли в типа зʼявиться своє відображення,
/// він отримує власну картку в `_itemsView`, як `_TrainingCard`.
class _TitleCard extends StatelessWidget {
  const _TitleCard({required this.icon, required this.title, this.onTap});

  final IconData icon;

  /// Назва: зашифрована з моделі (`LocalizedValue`, показує себе сама) або
  /// вже готовий рядок — у `Message` він незашифрований. Порожня — «без назви».
  final Object title;

  /// Перехід на екран обʼєкта. `null` — клікати нікуди (екрана немає).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: switch (title) {
              final LocalizedValue value => DecipheredText(
                  value: value,
                  style: theme.textTheme.bodyMedium,
                  emptyText: 'common.noName'.tr(),
                ),
              final String text => Text(
                  text.trim().isEmpty ? 'common.noName'.tr() : text,
                  style: theme.textTheme.bodyMedium,
                ),
              _ => const SizedBox.shrink(),
            },
          ),
          if (onTap != null)
            Icon(Icons.chevron_right, color: theme.colorScheme.outline),
        ],
      ),
    );

    if (onTap == null) {
      return Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(cardRadius),
        ),
        child: row,
      );
    }

    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(cardRadius),
        onTap: onTap,
        child: row,
      ),
    );
  }
}

/// Картка типу нагороди на головній: назва (шифроване поле) і залишок балів.
///
/// Натиск не веде нікуди — окремого екрана для типу нагороди немає;
/// змінюється він шестерінкою у списку «Награды → Point type».
class _PointTypeCard extends StatelessWidget {
  const _PointTypeCard({required this.pointType});

  final PointType pointType;

  /// Пароль ключа за назвою — для розшифровки [PointType.name].

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.card_giftcard, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                DecipheredText(
                  value: pointType.name,
                  style: theme.textTheme.bodyMedium,
                  emptyText: 'Тип #${pointType.id}',
                ),
                // `total_amount` рахує сервер; поки не порахував — прочерк.
                Text(
                  'Залишок: ${pointType.totalAmount ?? '—'}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({required this.title, required this.id});

  final String title;
  final int id;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(cardRadius),
        onTap: () => Modular.to.pushNamed(TrainingDetailRoute(id).path()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Text(title, style: theme.textTheme.bodyMedium),
              ),
              Icon(Icons.chevron_right, color: theme.colorScheme.outline),
            ],
          ),
        ),
      ),
    );
  }
}
