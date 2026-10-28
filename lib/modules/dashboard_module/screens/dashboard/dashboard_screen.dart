import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/event.dart';
import '../../../../domain/models/main_page_display_item.dart';
import '../../../../domain/models/training.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../../messages_module/cubits/messages/messages_cubit.dart';
import '../../../training_module/training_routes_config.dart';
import '../../cubits/current_events/current_events_cubit.dart';
import '../../cubits/main_page_display/main_page_display_cubit.dart';

/// Головний екран застосунку.
///
/// Показує закріплене «на головній» (`GET /api/main-page-display/`). Поки
/// підтримуємо лише тренування — інші типи пропускаємо (див. модель запису).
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
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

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
                  title: event.title.deciphered(_keyVault.passwordFor),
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
    final action = await showDialog<_EventAction>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.stop_circle_outlined),
                title: const Text('Завершить сейчас'),
                onTap: () => Navigator.of(context).pop(_EventAction.endNow),
              ),
              ListTile(
                leading: const Icon(Icons.event_busy_outlined),
                title: const Text('Завершить'),
                onTap: () => Navigator.of(context).pop(_EventAction.endAt),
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

  /// Секція «закріплене на головній» (лише тренування).
  Widget _mainPageDisplayView(MainPageDisplayState state) => switch (state) {
        MainPageDisplayLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
        MainPageDisplayFailed(:final message) => Center(child: Text(message)),
        MainPageDisplayReady(:final items) => _itemsView(items),
      };

  /// Список карток. Записи, які не вміємо показати (не тренування),
  /// відкидаємо — тож у списку лишаються готові тренування.
  Widget _itemsView(List<MainPageDisplayItem> items) {
    final trainings = [
      for (final item in items)
        if (item.toTraining() case final Training training?) training,
    ];

    if (trainings.isEmpty) {
      return Center(child: Text('dashboard.empty'.tr()));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final training in trainings)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _TrainingCard(title: training.title, id: training.id),
          ),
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

  final String title;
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
            child: Text(
              title.isEmpty ? 'common.noName'.tr() : title,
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
