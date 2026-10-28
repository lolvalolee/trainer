import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/content_type_repository.dart';
import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../data/repositories/main_page_display_repository.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';
import '../../regular_events_routes_config.dart';

/// Список регулярних подій.
class RegularEventsScreen extends StatefulWidget {
  const RegularEventsScreen({super.key});

  @override
  State<RegularEventsScreen> createState() => _RegularEventsScreenState();
}

class _RegularEventsScreenState extends State<RegularEventsScreen> {
  final RegularEventsCubit _cubit = Modular.get<RegularEventsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final MainPageDisplayRepository _mainPageDisplay =
      Modular.get<MainPageDisplayRepository>();
  final ContentTypeRepository _contentTypes = Modular.get<ContentTypeRepository>();

  @override
  void initState() {
    super.initState();
    if (_cubit.state is! RegularEventsReady) _cubit.load();
  }

  Future<void> _openCreate() async {
    // Список не перечитуємо: створення прилетить по WebSocket і оновить стан.
    await Modular.to.pushNamed(RegularEventCreateRoute().path());
  }

  /// Гарантує, що профіль завантажено, і повертає зону користувача.
  ///
  /// Профіль тягне dashboard, але екран може відкритися й без нього (прямий
  /// перехід) — тоді `user.timezone` порожній, і час пішов би як UTC. Тому
  /// перед запитом догружаємо профіль, якщо його ще немає.
  Future<String?> _resolveTimezone() async {
    if (_auth.state.user == null) {
      await _auth.loadProfile();
    }
    return _auth.state.user?.timezone;
  }

  /// Запускає подію [event]. Час старту береться за зоною профілю.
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

  /// Завершує подію [event]. Час завершення береться за зоною профілю.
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

  /// Відкриває модальне вікно дій над подією (по центру екрана).
  Future<void> _openActions(RegularEvent event) async {
    // Подія вже запускалась — тоді пропонуємо лише «Закончить», інакше «Начать».
    final isRunning = event.startedAt != null;
    final action = await showDialog<_EventAction>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // «Начать» і «Закончить» — взаємовиключні: показуємо лише одне.
              if (isRunning)
                ListTile(
                  leading: const Icon(Icons.stop),
                  title: const Text('Закончить'),
                  onTap: () => Navigator.of(context).pop(_EventAction.end),
                )
              else
                ListTile(
                  leading: const Icon(Icons.play_arrow),
                  title: const Text('Начать'),
                  onTap: () => Navigator.of(context).pop(_EventAction.start),
                ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Редактировать'),
                onTap: () => Navigator.of(context).pop(_EventAction.edit),
              ),
              ListTile(
                leading: const Icon(Icons.dashboard_customize_outlined),
                title: const Text('Добавить на главную'),
                onTap: () => Navigator.of(context).pop(_EventAction.assign),
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: theme.colorScheme.error),
                title: Text(
                  'Удалить',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop(_EventAction.delete),
              ),
            ],
          ),
        );
      },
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

  /// Відкриває форму редагування події [event].
  Future<void> _edit(RegularEvent event) async {
    await Modular.to.pushNamed(
      RegularEventCreateRoute().path(),
      arguments: event,
    );
  }

  /// Додає подію [event] на головну (`POST /api/dashboard/assign/`).
  Future<void> _assign(RegularEvent event) async {
    final contentTypeId = _contentTypes.idByName(RegularEvent.verboseName);
    if (contentTypeId == null) {
      AppNotice.error('Не вдалося визначити тип події');
      return;
    }
    try {
      await _mainPageDisplay.assign(
        contentTypeId: contentTypeId,
        objectId: event.id,
      );
      if (!mounted) return;
      AppNotice.success('Додано на головну');
    } catch (_) {
      if (!mounted) return;
      AppNotice.error('common.unknownError'.tr());
    }
  }

  /// Видаляє подію [event].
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
                    passwordFor: _keyVault.passwordFor,
                    onActions: _openActions,
                  ),
          },
        ),
      );
}

/// Список карток регулярних подій.
class _EventsList extends StatelessWidget {
  const _EventsList({
    required this.events,
    required this.passwordFor,
    required this.onActions,
  });

  final List<RegularEvent> events;

  /// Пароль ключа за назвою — щоб розшифрувати назву події.
  final String? Function(String name) passwordFor;

  /// Відкрити модальне вікно дій над подією (шестерёнка).
  final ValueChanged<RegularEvent> onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final event = events[index];
        final name = event.name.deciphered(passwordFor);
        final weekdays = [
          for (final day in event.weekdays)
            _weekdayLabel(day),
        ].where((label) => label.isNotEmpty).join(', ');
        // Подія триває, якщо є час старту й немає часу завершення.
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
                      child: Text(
                        name.isEmpty ? 'common.noName'.tr() : name,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                    // Індикатор стану: подія триває чи ні.
                    if (isRunning)
                      Icon(
                        Icons.play_circle_outline,
                        color: theme.colorScheme.primary,
                      ),
                    // Дії над подією: модальне вікно з кнопками.
                    IconButton(
                      icon: const Icon(Icons.settings_outlined),
                      tooltip: 'Налаштування',
                      onPressed: () => onActions(event),
                    ),
                  ],
                ),
                // Скільки часу вже триває подія (оновлюється щосекунди).
                _ElapsedSinceStart(startedAt: event.startedAt),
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

  /// Підпис дня тижня за його номером (0 — неділя … 6 — субота).
  String _weekdayLabel(int value) {
    for (final day in Weekday.values) {
      if (day.value == value) return day.label.tr();
    }
    return '';
  }
}

/// Дії над регулярною подією з модального вікна.
enum _EventAction { start, end, edit, assign, delete }

/// Показує, скільки часу вже минуло від старту події.
///
/// Якщо [startedAt] порожній — нічого не малює. Інакше щосекунди перераховує
/// різницю між «зараз» і часом старту та показує її як `HH:MM:SS`
/// (години можуть перевищувати 24).
class _ElapsedSinceStart extends StatefulWidget {
  const _ElapsedSinceStart({required this.startedAt});

  /// Час старту (ISO-рядок, як прийшов з сервера) або `null`.
  final String? startedAt;

  @override
  State<_ElapsedSinceStart> createState() => _ElapsedSinceStartState();
}

class _ElapsedSinceStartState extends State<_ElapsedSinceStart> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.startedAt != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(covariant _ElapsedSinceStart old) {
    super.didUpdateWidget(old);
    // Час старту міг з'явитися/зникнути — перезапускаємо таймер за потреби.
    if (old.startedAt != widget.startedAt) {
      _timer?.cancel();
      _timer = widget.startedAt == null
          ? null
          : Timer.periodic(const Duration(seconds: 1), (_) {
              if (mounted) setState(() {});
            });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final start = DateTime.tryParse(widget.startedAt ?? '');
    if (start == null) return const SizedBox.shrink();

    final elapsed = DateTime.now().difference(start);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 14, color: theme.colorScheme.outline),
          const SizedBox(width: 6),
          Text(_format(elapsed), style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }

  /// `HH:MM:SS` без обмеження на кількість годин.
  String _format(Duration elapsed) {
    final seconds = elapsed.isNegative ? Duration.zero : elapsed;
    final h = seconds.inHours.toString().padLeft(2, '0');
    final m = (seconds.inMinutes % 60).toString().padLeft(2, '0');
    final s = (seconds.inSeconds % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
