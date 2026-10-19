import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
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
                    onStart: _start,
                    onEnd: _end,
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
    required this.onStart,
    required this.onEnd,
  });

  final List<RegularEvent> events;

  /// Пароль ключа за назвою — щоб розшифрувати назву події.
  final String? Function(String name) passwordFor;

  /// Запустити подію (кнопка «Почати»).
  final ValueChanged<RegularEvent> onStart;

  /// Завершити подію (кнопка «Закінчити»).
  final ValueChanged<RegularEvent> onEnd;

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
                    // Кнопка дії: «Почати», якщо ще не почато; «Закінчити» —
                    // якщо подія триває.
                    if (isRunning)
                      FilledButton.tonalIcon(
                        onPressed: () => onEnd(event),
                        icon: const Icon(Icons.stop),
                        label: Text('regularEvents.finish'.tr()),
                      )
                    else
                      FilledButton.tonalIcon(
                        onPressed: () => onStart(event),
                        icon: const Icon(Icons.play_arrow),
                        label: Text('regularEvents.start'.tr()),
                      ),
                  ],
                ),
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
