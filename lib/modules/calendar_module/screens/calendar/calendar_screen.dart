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

/// Режими показу календаря.
enum _CalendarMode { week, day, month }

/// Екран «События»: календар у стилі Google Calendar.
///
/// Тиждень/день — часова сітка, де подія малюється блоком висотою за
/// тривалістю; місяць — сітка з мітками. Дані тягне [CalendarCubit] рівно за
/// видимий діапазон: свайп на інший тиждень/місяць = новий запит.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final CalendarCubit _cubit = Modular.get<CalendarCubit>();
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// Контролер подій пакета: сам розкладає їх по днях і годинах.
  final EventController<Event> _events = EventController<Event>();

  _CalendarMode _mode = _CalendarMode.week;

  /// День, навколо якого будується видимий діапазон.
  late DateTime _anchor = _today();

  /// Чи поточний стан кубіта вже розкладено в [_events].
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

  /// Межі видимого діапазону для режиму [_mode] навколо [anchor].
  ///
  /// Тиждень починається з понеділка (як у понеділок-першого `WeekView`),
  /// місяць — з першого числа до першого числа наступного.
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

  /// Вантажить діапазон для поточного режиму.
  ///
  /// Зону профілю бере з ядра: без неї межі дня/тижня йшли б з офсетом
  /// локальної машини, а не користувача.
  Future<void> _loadForMode(DateTime anchor) async {
    if (_auth.state.user == null) {
      await _auth.loadProfile();
    }
    if (!mounted) return;
    _applied = false;
    final (from, until) = _rangeFor(_mode, anchor);
    await _cubit.loadRange(from, until, timezone: _auth.state.user?.timezone);
  }

  /// Перемикає режим і тягне дані під нього.
  void _setMode(_CalendarMode mode) {
    if (mode == _mode) return;
    setState(() => _mode = mode);
    _loadForMode(_anchor);
  }

  /// Переходить на сусідній тиждень/день/місяць (кнопки ‹ › у заголовку).
  void _shift(int delta) {
    final next = switch (_mode) {
      _CalendarMode.week => DateTime(_anchor.year, _anchor.month, _anchor.day + 7 * delta),
      _CalendarMode.day => DateTime(_anchor.year, _anchor.month, _anchor.day + delta),
      _CalendarMode.month => DateTime(_anchor.year, _anchor.month + delta),
    };
    setState(() => _anchor = next);
    _loadForMode(next);
  }

  /// Відкриває форму створення события на обраний (або поточний) день.
  Future<void> _openCreate() async {
    final result = await Modular.to.pushNamed(EventCreateRoute().path());
    if (!mounted) return;
    // Повернулось створене событие — перечитаємо видимий діапазон.
    if (result is Event) _loadForMode(_anchor);
  }

  /// Відкриває форму редагування события [id].
  Future<void> _openEdit(int id) async {
    final result = await Modular.to.pushNamed(EventEditRoute(id).path());
    if (!mounted) return;
    if (result is Event) _loadForMode(_anchor);
  }

  /// Кладе всі завантажені події в контролер пакета.
  ///
  /// Викликається з `build`, але лише один раз на новий стан — інакше
  /// `notifyListeners` контролера зациклив би перемальовку.
  void _applyEvents(List<Event> source) {
    if (_applied) return;
    _applied = true;
    // Відкладаємо на кадр: у самому `build` чужий контролер ще не має
    // слухачів, а `notifyListeners` під час побудови небезпечний.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _events.clear();
      _events.addAll([for (final event in source) _toCalendarEvent(event)]);
    });
  }

  /// Перетворює доменну подію на `CalendarEventData` пакета.
  CalendarEventData<Event> _toCalendarEvent(Event event) {
    final start = _parse(event.start);
    final end = _parse(event.end);
    final day = start ?? DateTime.now();
    final accent = Theme.of(context).colorScheme.primary;

    return CalendarEventData<Event>(
      event: event,
      date: day,
      // Назву в сітці малює `_eventTileBuilder` з `DecipheredText` за
      // `event.event`; поле пакета обовʼязкове, але не використовується.
      title: '',
      // Гранична подія без часу старту — «весь день», щоб не зникла з сітки.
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

  /// «10:00 — 11:30» для підпису блоку.
  String? _timeRange(DateTime? start, DateTime? end) {
    String hhmm(DateTime value) =>
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    if (start == null) return null;
    if (end == null) return hhmm(start);
    return '${hhmm(start)} — ${hhmm(end)}';
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'События',
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        actions: [
          _ModeSwitcher(mode: _mode, onChanged: _setMode),
          IconButton(
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Назад',
            onPressed: () => _shift(-1),
          ),
          IconButton(
            icon: const Icon(Icons.today_outlined),
            tooltip: 'Сьогодні',
            onPressed: () {
              final today = _today();
              setState(() => _anchor = today);
              _loadForMode(today);
            },
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Вперед',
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
              // Свайп на сусідній тиждень: тягнемо його дані.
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

  /// Блок події в тижні/дні: назва + час, колір — акцент теми.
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
          // Джерело назви — `event` самого пакета (`CalendarEventData.event`),
          // а не рядок `title`: текст має показувати себе сам, щоб
          // перебудуватися на введений пароль.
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

/// Перемикач «День | Тиждень | Місяць» у заголовку.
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
        segments: const [
          ButtonSegment(value: _CalendarMode.day, label: Text('День')),
          ButtonSegment(value: _CalendarMode.week, label: Text('Тиждень')),
          ButtonSegment(value: _CalendarMode.month, label: Text('Місяць')),
        ],
        selected: {mode},
        onSelectionChanged: (selection) => onChanged(selection.first),
      );
}
