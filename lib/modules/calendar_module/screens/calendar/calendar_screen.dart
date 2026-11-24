import 'package:calendar_view/calendar_view.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/event.dart';
import '../../../../domain/models/localized_value.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../core/auth_cubit.dart';
import '../../cubits/calendar/calendar_cubit.dart';
import '../../calendar_routes_config.dart';

/// Calendar display modes.
enum _CalendarMode { week, day, month }

/// The events screen: a calendar in Google Calendar style.
///
/// Week/day are a time grid where an event is drawn as a block whose height is
/// its duration; month is a grid with markers. [CalendarCubit] pulls data for
/// exactly the visible range: a swipe to another week/month means a new
/// request.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final CalendarCubit _cubit = Modular.get<CalendarCubit>();
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// The package's event controller: it lays events out by day and hour.
  final EventController<Event> _events = EventController<Event>();

  _CalendarMode _mode = _CalendarMode.week;

  /// The day the visible range is built around.
  late DateTime _anchor = _today();

  /// Whether the cubit's current state is already laid out in [_events].
  bool _applied = false;

  @override
  void initState() {
    super.initState();
    _loadForMode(_anchor);
  }

  @override
  void dispose() {
    _events.dispose();
    super.dispose();
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// The visible range bounds for [_mode] around [anchor].
  ///
  /// A week starts on Monday (as with a Monday-first `WeekView`), a month runs
  /// from the first day to the first day of the next one.
  (DateTime, DateTime) _rangeFor(_CalendarMode mode, DateTime anchor) =>
      switch (mode) {
        _CalendarMode.week => (
            DateTime(anchor.year, anchor.month, anchor.day - (anchor.weekday - 1)),
            DateTime(anchor.year, anchor.month, anchor.day - (anchor.weekday - 1) + 7),
          ),
        _CalendarMode.day => (
            DateTime(anchor.year, anchor.month, anchor.day),
            DateTime(anchor.year, anchor.month, anchor.day + 1),
          ),
        _CalendarMode.month => (
            DateTime(anchor.year, anchor.month),
            DateTime(anchor.year, anchor.month + 1),
          ),
      };

  /// Loads the range for the current mode.
  ///
  /// The profile timezone comes from the core: without it the day/week bounds
  /// would go out with the local machine's offset, not the user's.
  Future<void> _loadForMode(DateTime anchor) async {
    if (_auth.state.user == null) {
      await _auth.loadProfile();
    }
    if (!mounted) return;
    _applied = false;
    final (from, until) = _rangeFor(_mode, anchor);
    await _cubit.loadRange(from, until, timezone: _auth.state.user?.timezone);
  }

  /// Switches the mode and pulls data for it.
  void _setMode(_CalendarMode mode) {
    if (mode == _mode) return;
    setState(() => _mode = mode);
    _loadForMode(_anchor);
  }

  /// Moves to the neighbouring week/day/month (the ‹ › buttons in the header).
  void _shift(int delta) {
    final next = switch (_mode) {
      _CalendarMode.week => DateTime(_anchor.year, _anchor.month, _anchor.day + 7 * delta),
      _CalendarMode.day => DateTime(_anchor.year, _anchor.month, _anchor.day + delta),
      _CalendarMode.month => DateTime(_anchor.year, _anchor.month + delta),
    };
    setState(() => _anchor = next);
    _loadForMode(next);
  }

  /// Opens the event creation form for the chosen (or current) day.
  Future<void> _openCreate() async {
    final result = await Modular.to.pushNamed(EventCreateRoute().path());
    if (!mounted) return;
    // An event came back from creation — reload the visible range.
    if (result is Event) _loadForMode(_anchor);
  }

  /// Opens the edit form for the event [id].
  Future<void> _openEdit(int id) async {
    final result = await Modular.to.pushNamed(EventEditRoute(id).path());
    if (!mounted) return;
    if (result is Event) _loadForMode(_anchor);
  }

  /// Puts all loaded events into the package controller.
  ///
  /// Called from `build`, but only once per new state — otherwise the
  /// controller's `notifyListeners` would loop the repaint.
  void _applyEvents(List<Event> source) {
    if (_applied) return;
    _applied = true;
    // Deferred to a frame: inside `build` the foreign controller has no
    // listeners yet, and `notifyListeners` during a build is unsafe.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _events.clear();
      _events.addAll([for (final event in source) _toCalendarEvent(event)]);
    });
  }

  /// Converts a domain event into the package's `CalendarEventData`.
  CalendarEventData<Event> _toCalendarEvent(Event event) {
    final start = _parse(event.start);
    final end = _parse(event.end);
    final day = start ?? DateTime.now();
    final accent = Theme.of(context).colorScheme.primary;

    return CalendarEventData<Event>(
      event: event,
      date: day,
      // The grid title is drawn by `_eventTileBuilder` via `DecipheredText`
      // from `event.event`; the package field is required but unused.
      title: '',
      // An edge event without a start time is an "all day" one, so it does not
      // disappear from the grid.
      startTime: start,
      endTime: end ?? start?.add(const Duration(hours: 1)),
      color: event.canceled
          ? Theme.of(context).colorScheme.outline
          : accent,
      description: _timeRange(start, end),
      titleStyle: const TextStyle(color: Colors.white, fontSize: 12),
      descriptionStyle: const TextStyle(color: Colors.white70, fontSize: 11),
    );
  }

  DateTime? _parse(String? iso) {
    if (iso == null || iso.isEmpty) return null;
    return DateTime.tryParse(iso);
  }

  /// "10:00 — 11:30" for the block label.
  String? _timeRange(DateTime? start, DateTime? end) {
    String hhmm(DateTime value) =>
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    if (start == null) return null;
    if (end == null) return hhmm(start);
    return '${hhmm(start)} — ${hhmm(end)}';
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'calendar.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        actions: [
          _ModeSwitcher(mode: _mode, onChanged: _setMode),
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'calendar.back'.tr(),
            onPressed: () => _shift(-1),
          ),
          IconButton(
            icon: const Icon(Icons.today_outlined),
            tooltip: 'calendar.today'.tr(),
            onPressed: () {
              final today = _today();
              setState(() => _anchor = today);
              _loadForMode(today);
            },
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'calendar.forward'.tr(),
            onPressed: () => _shift(1),
          ),
          const SizedBox(width: 8),
        ],
        child: BlocBuilder<CalendarCubit, CalendarState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            CalendarLoading() => const Center(child: CircularProgressIndicator()),
            CalendarFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: () => _loadForMode(_anchor),
              ),
            CalendarReady(:final events) => _calendar(events),
          },
        ),
      );

  Widget _calendar(List<Event> events) {
    _applyEvents(events);
    final locale = context.locale.toString();

    return CalendarControllerProvider<Event>(
      controller: _events,
      child: switch (_mode) {
        _CalendarMode.week => WeekView<Event>(
            initialDay: _anchor,
            startDay: WeekDays.monday,
            minDay: DateTime(_anchor.year - 1),
            maxDay: DateTime(_anchor.year + 1, 12, 31),
            startHour: 6,
            endHour: 23,
            heightPerMinute: 1.1,
            showVerticalLines: true,
            weekTitleHeight: 44,
            headerStyle: const HeaderStyle(
              headerTextStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            onPageChange: (date, page) {
              // A swipe to the neighbouring week: pull its data.
              _anchor = date;
              _loadForMode(date);
            },
            onEventTap: (events, date) {
              if (events.isNotEmpty) _openEdit(events.first.event!.id);
            },
            eventTileBuilder: _eventTileBuilder,
          ),
        _CalendarMode.day => DayView<Event>(
            initialDay: _anchor,
            minDay: DateTime(_anchor.year - 1),
            maxDay: DateTime(_anchor.year + 1, 12, 31),
            startHour: 6,
            endHour: 23,
            heightPerMinute: 1.4,
            headerStyle: const HeaderStyle(
              headerTextStyle: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            timeStringBuilder: (date, {secondaryDate}) =>
                DateFormat.Hm(locale).format(date),
            onPageChange: (date, page) {
              _anchor = date;
              _loadForMode(date);
            },
            eventTileBuilder: _eventTileBuilder,
          ),
        _CalendarMode.month => MonthView<Event>(
            monthViewStyle: MonthViewStyle(
              showBorder: true,
              borderColor: const Color(0x22000000),
              initialMonth: _anchor,
              minMonth: DateTime(_anchor.year - 1),
              maxMonth: DateTime(_anchor.year + 1, 12, 31),
            ),
          ),
      },
    );
  }

  /// An event block in the week/day view: title + time, coloured by the theme
  /// accent.
  Widget _eventTileBuilder(
    DateTime date,
    List<CalendarEventData<Event>> events,
    Rect boundary,
    DateTime startDuration,
    DateTime endDuration,
  ) {
    if (events.isEmpty) return const SizedBox.shrink();
    final event = events.first;
    final domain = event.event;
    final hasRoom = boundary.height > 34;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 1),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: event.color,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // The title source is the package's own `event`
          // (`CalendarEventData.event`), not the `title` string: the text has
          // to render itself so it rebuilds when a password is entered.
          DecipheredText(
            value: domain?.title ?? const LocalizedValue(value: ''),
            emptyText: 'common.noName'.tr(),
            maxLines: hasRoom ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              height: 1.15,
            ),
          ),
          if (hasRoom && event.description != null) ...[
            const SizedBox(height: 2),
            Text(
              event.description!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 10.5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The "Day | Week | Month" switcher in the header.
class _ModeSwitcher extends StatelessWidget {
  const _ModeSwitcher({required this.mode, required this.onChanged});

  final _CalendarMode mode;
  final ValueChanged<_CalendarMode> onChanged;

  @override
  Widget build(BuildContext context) => SegmentedButton<_CalendarMode>(
        showSelectedIcon: false,
        style: const ButtonStyle(
          visualDensity: VisualDensity.compact,
          minimumSize: WidgetStatePropertyAll(Size(0, 32)),
        ),
        segments: [
          ButtonSegment(
            value: _CalendarMode.day,
            label: Text('calendar.day'.tr()),
          ),
          ButtonSegment(
            value: _CalendarMode.week,
            label: Text('calendar.week'.tr()),
          ),
          ButtonSegment(
            value: _CalendarMode.month,
            label: Text('calendar.month'.tr()),
          ),
        ],
        selected: {mode},
        onSelectionChanged: (selection) => onChanged(selection.first),
      );
}
