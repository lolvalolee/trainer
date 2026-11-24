import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/main_page_display_repository.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../core/auth_cubit.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';
import '../../regular_events_routes_config.dart';
import 'elapsed_since_start.dart';

/// The regular events list.
class RegularEventsScreen extends StatefulWidget {
  const RegularEventsScreen({super.key});

  @override
  State<RegularEventsScreen> createState() => _RegularEventsScreenState();
}

class _RegularEventsScreenState extends State<RegularEventsScreen> {
  final RegularEventsCubit _cubit = Modular.get<RegularEventsCubit>();
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final MainPageDisplayRepository _mainPageDisplay =
      Modular.get<MainPageDisplayRepository>();

  @override
  void initState() {
    super.initState();
    // The cubit is a singleton, so reopening the screen finds the list already
    // in the state: it is shown and silently reloaded, with no spinner and no
    // data disappearing on an error.
    if (_cubit.state is! RegularEventsReady) {
      _cubit.load();
    } else {
      _cubit.refresh();
    }
  }

  Future<void> _openCreate() async {
    // The list is not reloaded: the creation arrives over the WebSocket and
    // updates the state.
    await Modular.to.pushNamed(RegularEventCreateRoute().path());
  }

  /// Makes sure the profile is loaded and returns the user's timezone.
  ///
  /// The dashboard pulls the profile, but the screen can open without it (a
  /// direct navigation) — then `user.timezone` is empty and the time would go
  /// out as UTC. So the profile is fetched first when missing.
  Future<String?> _resolveTimezone() async {
    if (_auth.state.user == null) {
      await _auth.loadProfile();
    }
    return _auth.state.user?.timezone;
  }

  /// Starts the event [event]. The start time uses the profile timezone.
  Future<void> _start(RegularEvent event) async {
    final timezone = await _resolveTimezone();
    if (!mounted) return;
    final ok = await _cubit.start(event: event, timezone: timezone);
    if (!mounted) return;
    if (ok) {
      AppNotice.success('regularEvents.started'.tr());
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }

  /// Ends the event [event]. The end time uses the profile timezone.
  Future<void> _end(RegularEvent event) async {
    final timezone = await _resolveTimezone();
    if (!mounted) return;
    final ok = await _cubit.end(id: event.id, timezone: timezone);
    if (!mounted) return;
    if (ok) {
      AppNotice.success('regularEvents.finished'.tr());
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }

  /// Opens the action dialog for an event (centred on screen).
  Future<void> _openActions(RegularEvent event) async {
    // A started event offers "end" only, otherwise "start".
    final isRunning = event.startedAt != null;
    final action = await showActionsDialog<_EventAction>(
      context,
      actions: [
        // "Start" and "end" are mutually exclusive: only one is shown.
        if (isRunning)
          const DialogAction(
            label: 'Закончить',
            icon: Icons.stop,
            value: _EventAction.end,
          )
        else
          const DialogAction(
            label: 'Начать',
            icon: Icons.play_arrow,
            value: _EventAction.start,
          ),
        const DialogAction(
          label: 'Редактировать',
          icon: Icons.edit_outlined,
          value: _EventAction.edit,
        ),
        const DialogAction(
          label: 'Добавить на главную',
          icon: Icons.dashboard_customize_outlined,
          value: _EventAction.assign,
        ),
        const DialogAction(
          label: 'Удалить',
          icon: Icons.delete_outline,
          destructive: true,
          value: _EventAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _EventAction.start:
        await _start(event);
      case _EventAction.end:
        await _end(event);
      case _EventAction.edit:
        await _edit(event);
      case _EventAction.assign:
        await _assign(event);
      case _EventAction.delete:
        await _delete(event);
    }
  }

  /// Opens the edit form for the event [event].
  Future<void> _edit(RegularEvent event) async {
    await Modular.to.pushNamed(
      RegularEventCreateRoute().path(),
      arguments: event,
    );
  }

  /// Pins the event [event] to the home page (`POST /api/dashboard/assign/`).
  Future<void> _assign(RegularEvent event) async {
    try {
      await _mainPageDisplay.assignByName(
        contentTypeName: RegularEvent.verboseName,
        objectId: event.id,
      );
      if (!mounted) return;
      AppNotice.success('Додано на головну');
    } catch (e) {
      if (!mounted) return;
      // The cause text (the server, or a type missing from the reference).
      AppNotice.error('$e'.replaceFirst('Bad state: ', ''));
    }
  }

  /// Deletes the event [event].
  Future<void> _delete(RegularEvent event) async {
    final ok = await _cubit.delete(event.id);
    if (!mounted) return;
    if (ok) {
      AppNotice.success('Видалено');
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'regularEvents.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<RegularEventsCubit, RegularEventsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            RegularEventsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            RegularEventsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            RegularEventsReady(:final events) => events.isEmpty
                ? AppMessage(
                    icon: Icons.event_available_outlined,
                    title: 'regularEvents.empty'.tr(),
                  )
                : _EventsList(
                    events: events,
                    onActions: _openActions,
                    onOpen: _openDetail,
                  ),
          },
        ),
      );

  /// Opens the details screen for the event [event].
  Future<void> _openDetail(RegularEvent event) async {
    await Modular.to.pushNamed(RegularEventDetailRoute(event.id).path());
  }
}

/// The list of regular event cards.
class _EventsList extends StatelessWidget {
  const _EventsList({
    required this.events,
    required this.onActions,
    required this.onOpen,
  });

  final List<RegularEvent> events;

  /// Пароль ключа за назвою — щоб розшифрувати назву події.

  /// Open the action dialog for an event (the settings icon).
  final ValueChanged<RegularEvent> onActions;

  /// Open the event details screen (a tap on the title).
  final ValueChanged<RegularEvent> onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final event = events[index];
        final weekdays = [
          for (final day in event.weekdays)
            _weekdayLabel(day),
        ].where((label) => label.isNotEmpty).join(', ');
        // An event is running when it has a start time and no end time.
        final isRunning = event.startedAt != null;

        return Material(
          key: ValueKey(event.id),
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(cardRadius),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      // A tap on the title opens the event details screen.
                      child: InkWell(
                        onTap: () => onOpen(event),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: DecipheredText(
                            value: event.name,
                            style: theme.textTheme.bodyMedium,
                            emptyText: 'common.noName'.tr(),
                          ),
                        ),
                      ),
                    ),
                    // State indicator: whether the event is running.
                    if (isRunning)
                      Icon(
                        Icons.play_circle_outline,
                        color: theme.colorScheme.primary,
                      ),
                    // Actions on the event: a dialog with buttons.
                    IconButton(
                      icon: const Icon(Icons.settings_outlined),
                      tooltip: 'Налаштування',
                      onPressed: () => onActions(event),
                    ),
                  ],
                ),
                // How long the event has been running (updates every second).
                ElapsedSinceStart(startedAt: event.startedAt),
                if (weekdays.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: theme.colorScheme.outline,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          weekdays,
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                ],
                if (event.tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final tag in event.tags)
                        Chip(
                          label: Text(tag),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  /// The weekday label for its number (0 is Sunday … 6 is Saturday).
  String _weekdayLabel(int value) {
    for (final day in Weekday.values) {
      if (day.value == value) return day.label.tr();
    }
    return '';
  }
}

/// Actions on a regular event from the dialog.
enum _EventAction { start, end, edit, assign, delete }
