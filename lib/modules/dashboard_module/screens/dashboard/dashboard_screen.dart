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
import '../../../../widgets/app_core/bootstrap_grid.dart';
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

/// The app's main screen.
///
/// Shows what is pinned to the home page (`GET /api/main-page-display/`).
/// Trainings and point types are the ones with their own cards; the rest fall
/// back to a title-only card (see the item model).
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
    // The profile may already be loaded after login — do not repeat the call.
    if (_auth.state.user == null) _auth.loadProfile();
    // The keys are needed by the panel icon on every screen — load right away.
    _keys.load();
    // Unread messages — for the panel badge on every screen.
    _messages.load();
    // What is pinned to the home page.
    _mainPageDisplay.load();
    // Current events (happening right now).
    _currentEvents.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'dashboard.title'.tr(),
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            // Current events on top, because that is what is happening now.
            BlocBuilder<CurrentEventsCubit, CurrentEventsState>(
              bloc: _currentEvents,
              builder: (context, state) => _currentEventsView(state),
            ),
            // What is pinned to the home page.
            BlocBuilder<MainPageDisplayCubit, MainPageDisplayState>(
              bloc: _mainPageDisplay,
              builder: (context, state) => _mainPageDisplayView(state),
            ),
          ],
        ),
      );

  /// The current-events section.
  Widget _currentEventsView(CurrentEventsState state) => switch (state) {
        CurrentEventsLoading() => const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Center(child: CircularProgressIndicator()),
          ),
        // A read error for current events must not break the home screen —
        // the section is simply hidden.
        CurrentEventsFailed() => const SizedBox.shrink(),
        CurrentEventsReady(:final events) =>
          events.isEmpty ? const SizedBox.shrink() : _eventsList(events),
      };

  /// The list of current-event cards.
  ///
  /// The same `col-sm-3` grid as the home-page cards: four events in a row on
  /// a wide screen instead of one card per row.
  Widget _eventsList(List<Event> events) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                'dashboard.currentEvents'.tr(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            BootstrapGrid(
              children: [
                for (final event in events)
                  BootstrapCol(
                    sm: 3,
                    child: _EventCard(
                      title: event.title,
                      isRunning: event.isRunning,
                      canceled: event.canceled,
                      onSettings: () => _openEventActions(event),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );

  /// The profile timezone — so the `end` time goes out with the right offset.
  Future<String?> _resolveTimezone() async {
    if (_auth.state.user == null) {
      await _auth.loadProfile();
    }
    return _auth.state.user?.timezone;
  }

  /// Opens the action dialog for an event (centred on screen).
  Future<void> _openEventActions(Event event) async {
    final action = await showActionsDialog<_EventAction>(
      context,
      actions: [
        DialogAction(
          label: 'dashboard.endNow'.tr(),
          icon: Icons.stop_circle_outlined,
          value: _EventAction.endNow,
        ),
        DialogAction(
          label: 'dashboard.endAt'.tr(),
          icon: Icons.event_busy_outlined,
          value: _EventAction.endAt,
        ),
        DialogAction(
          label: 'common.delete'.tr(),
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

  /// Finishes the event at the current time.
  Future<void> _endNow(Event event) async {
    final timezone = await _resolveTimezone();
    if (!mounted) return;
    final ok = await _currentEvents.endNow(id: event.id, timezone: timezone);
    if (!mounted) return;
    _showResult(ok);
  }

  /// Opens the end-time picker (defaulting to now) and finishes the event.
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

  /// Deletes the event.
  Future<void> _deleteEvent(Event event) async {
    final ok = await _currentEvents.delete(event.id);
    if (!mounted) return;
    _showResult(ok);
  }

  void _showResult(bool ok) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          (ok ? 'common.done' : 'dashboard.actionFailed').tr(),
        ),
      ),
    );
  }

  /// The "pinned to the home page" section (trainings and point types).
  Widget _mainPageDisplayView(MainPageDisplayState state) => switch (state) {
        MainPageDisplayLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
        MainPageDisplayFailed(:final message) => Center(child: Text(message)),
        MainPageDisplayReady(:final items) => _itemsView(items),
      };

  /// The card list.
  ///
  /// The order is the server's: cards of different types intermix in the order
  /// the objects were pinned. `to<Model>()` on the item model tells the type,
  /// and each type has its own card.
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
        // There is no screen for a single status — only the shared list.
        cards.add(
          _TitleCard(
            icon: Icons.badge_outlined,
            title: userStatus.name,
          ),
        );
      } else if (item.toNote() case final Note note?) {
        // There is no screen for a single note — only the list and creation.
        cards.add(
          _TitleCard(
            icon: Icons.sticky_note_2_outlined,
            title: note.text,
          ),
        );
      } else if (item.toMessage() case final Message message?) {
        // There is no screen for a single message — only the shared list.
        cards.add(
          _TitleCard(icon: Icons.message_outlined, title: message.title),
        );
      }
    }

    if (cards.isEmpty) {
      return Center(child: Text('dashboard.empty'.tr()));
    }

    // A Bootstrap-like grid: `sm: 3` is `col-sm-3`, so four cards fit a row
    // on a wide screen instead of one card per row on a monitor.
    return BootstrapGrid(
      children: [
        for (final card in cards) BootstrapCol(sm: 3, child: card),
      ],
    );
  }
}

/// A single current-event card: title, state marker and the settings icon.
class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.title,
    required this.isRunning,
    required this.canceled,
    required this.onSettings,
  });

  /// The encrypted event title; it renders itself (`DecipheredText`).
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
                // A cancelled event is muted and struck through.
                decoration: canceled ? TextDecoration.lineThrough : null,
                color: canceled ? theme.colorScheme.outline : null,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'common.settings'.tr(),
            onPressed: onSettings,
          ),
        ],
      ),
    );
  }
}

/// Actions on an event from the dialog.
enum _EventAction { endNow, endAt, delete }

/// Asks for the date and then the time. Returns `null` if either step is
/// cancelled.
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

/// A home-page card for an object that so far shows only its title.
///
/// Shared by every type except trainings and point types: those have their own
/// cards with extra data. When a type needs its own rendering it gets its own
/// card in `_itemsView`, like `_TrainingCard`.
class _TitleCard extends StatelessWidget {
  const _TitleCard({required this.icon, required this.title, this.onTap});

  final IconData icon;

  /// The title: encrypted from the model (`LocalizedValue`, renders itself) or
  /// a ready string — in `Message` it is not encrypted. Empty means "no name".
  final Object title;

  /// Navigation to the object's screen. `null` — nothing to tap (no screen).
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

/// A home-page point-type card: the name (an encrypted field) and the balance.
///
/// A tap leads nowhere — there is no screen for a single point type; it is
/// edited via the settings icon in the "Rewards -> Point type" list.
class _PointTypeCard extends StatelessWidget {
  const _PointTypeCard({required this.pointType});

  final PointType pointType;

  /// The point type shown by this card.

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
                  emptyText: 'dashboard.pointTypeFallback'.tr(args: ['${pointType.id}']),
                ),
                // `total_amount` is computed by the server; a dash until it
                // does.
                Text(
                  'dashboard.remainder'.tr(
                    args: ['${pointType.totalAmount ?? '—'}'],
                  ),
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
