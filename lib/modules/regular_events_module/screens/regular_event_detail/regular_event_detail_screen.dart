import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../domain/models/event.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/regular_event_detail/regular_event_detail_cubit.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';
import '../../cubits/sub_tasks/sub_tasks_cubit.dart';
import '../../regular_events_routes_config.dart';
import 'sub_tasks_tab.dart';

/// Екран перегляду однієї регулярної події.
///
/// Зверху — назва події, нижче два таби:
/// - «События» — екземпляри події (`GET /api/event/?regular_event=<id>`);
/// - «Условия» — правила з `/api/condition/` (так само, як у привычок).
///
/// Сама подія береться з уже завантаженого списку [RegularEventsCubit]; таби
/// тягне [RegularEventDetailCubit].
class RegularEventDetailScreen extends StatefulWidget {
  const RegularEventDetailScreen({super.key, required this.eventId});

  /// Id події з маршруту.
  final int eventId;

  @override
  State<RegularEventDetailScreen> createState() =>
      _RegularEventDetailScreenState();
}

class _RegularEventDetailScreenState extends State<RegularEventDetailScreen> {
  final RegularEventsCubit _listCubit = Modular.get<RegularEventsCubit>();
  final RegularEventDetailCubit _detailCubit =
      Modular.get<RegularEventDetailCubit>();
  final SubTasksCubit _subTasksCubit = Modular.get<SubTasksCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    // Список міг ще не завантажитись — тоді назву події не показати.
    if (_listCubit.state is! RegularEventsReady) _listCubit.load();
    _detailCubit.load(widget.eventId);
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: AppPage(
          title: 'regularEvents.title'.tr(),
          child: BlocBuilder<RegularEventsCubit, RegularEventsState>(
            bloc: _listCubit,
            builder: (context, listState) {
              final event = _findEvent(listState);
              final passwordFor = _keyVault.passwordFor;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (event != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        _title(event, passwordFor),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  const TabBar(
                    tabs: [
                      Tab(text: 'События'),
                      Tab(text: 'Условия'),
                      Tab(text: 'Подзадачи'),
                    ],
                  ),
                  Expanded(
                    child: BlocBuilder<RegularEventDetailCubit,
                        RegularEventDetailState>(
                      bloc: _detailCubit,
                      builder: (context, state) => switch (state) {
                        RegularEventDetailLoading() => const Center(
                            child: CircularProgressIndicator(),
                          ),
                        RegularEventDetailFailed(:final message) => AppMessage(
                            icon: Icons.error_outline,
                            title: 'common.unknownError'.tr(),
                            subtitle: message,
                            actionLabel: 'common.retry'.tr(),
                            onAction: () => _detailCubit.load(widget.eventId),
                          ),
                        RegularEventDetailReady(
                          :final events,
                          :final eventsError,
                          :final conditions,
                        ) =>
                          TabBarView(
                            children: [
                              _EventsTab(
                                events: events,
                                error: eventsError,
                                passwordFor: passwordFor,
                                onRetry: () =>
                                    _detailCubit.loadEvents(widget.eventId),
                              ),
                              _ConditionsTab(
                                conditions: conditions,
                                passwordFor: passwordFor,
                                onRetry: () =>
                                    _detailCubit.loadConditions(widget.eventId),
                                onAdd: _openCreateCondition,
                              ),
                              SubTasksTab(
                                regularEventId: widget.eventId,
                                passwordFor: passwordFor,
                                cubit: _subTasksCubit,
                              ),
                            ],
                          ),
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      );

  /// Відкриває форму створення умови, після повернення освіжає список.
  Future<void> _openCreateCondition() async {
    await Modular.to.pushNamed(
      RegularEventConditionCreateRoute(widget.eventId).path(),
    );
    if (mounted) _detailCubit.loadConditions(widget.eventId);
  }

  /// Знаходить подію за id у стані списку (або `null`).
  RegularEvent? _findEvent(RegularEventsState state) {
    if (state is! RegularEventsReady) return null;
    for (final event in state.events) {
      if (event.id == widget.eventId) return event;
    }
    return null;
  }

  /// Назва події (розшифрована, з фолбеком).
  String _title(
    RegularEvent event,
    String? Function(String name) passwordFor,
  ) {
    final name = event.name.deciphered(passwordFor);
    return name.isEmpty ? 'common.noName'.tr() : name;
  }
}

/// Таб «События»: список екземплярів регулярної події.
class _EventsTab extends StatelessWidget {
  const _EventsTab({
    required this.events,
    required this.error,
    required this.passwordFor,
    required this.onRetry,
  });

  final List<Event> events;

  /// Помилка завантаження подій (`null`, якщо все гаразд).
  final String? error;

  /// Пароль ключа за назвою — щоб розшифрувати заголовок події.
  final String? Function(String name) passwordFor;

  /// Повторити завантаження після помилки.
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return AppMessage(
        icon: Icons.error_outline,
        title: 'common.unknownError'.tr(),
        subtitle: error!.isEmpty ? null : error,
        actionLabel: 'common.retry'.tr(),
        onAction: onRetry,
      );
    }
    if (events.isEmpty) {
      return const AppMessage(
        icon: Icons.event_note_outlined,
        title: 'Событий пока нет',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: events.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) => _EventCard(
        events[index],
        passwordFor: passwordFor,
      ),
    );
  }
}

/// Картка одного екземпляра події: заголовок, час, статус.
class _EventCard extends StatelessWidget {
  const _EventCard(this.event, {required this.passwordFor});

  final Event event;
  final String? Function(String name) passwordFor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = event.title.deciphered(passwordFor);

    return Container(
      key: ValueKey(event.id),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title.isEmpty ? 'common.noName'.tr() : title,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
              if (event.isRunning)
                Icon(
                  Icons.play_circle_outline,
                  color: theme.colorScheme.primary,
                ),
              if (event.canceled)
                Icon(Icons.cancel_outlined, color: theme.colorScheme.error),
            ],
          ),
          const SizedBox(height: 6),
          _InfoRow(
            icon: Icons.play_arrow_outlined,
            text: _formatDateTime(event.start),
          ),
          if (event.end != null) ...[
            const SizedBox(height: 4),
            _InfoRow(
              icon: Icons.stop_outlined,
              text: _formatDateTime(event.end),
            ),
          ],
        ],
      ),
    );
  }

  /// `dd.MM.yyyy HH:mm` із ISO-рядка (порожній — прочерк).
  String _formatDateTime(String? value) {
    final parsed = DateTime.tryParse(value ?? '');
    if (parsed == null) return '—';
    final d = parsed.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)}.${d.year} '
        '${two(d.hour)}:${two(d.minute)}';
  }
}

/// Таб «Условия»: список умов регулярної події зі станами.
class _ConditionsTab extends StatelessWidget {
  const _ConditionsTab({
    required this.conditions,
    required this.passwordFor,
    required this.onRetry,
    required this.onAdd,
  });

  final RegularEventConditionsState conditions;

  /// Пароль ключа за назвою — щоб розшифрувати назву обʼєкта умови.
  final String? Function(String name) passwordFor;

  /// Повторити завантаження після помилки.
  final VoidCallback onRetry;

  /// Відкрити форму створення умови.
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          // Кнопка створення — над списком, доступна в будь-якому стані.
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add),
                label: Text('common.add'.tr()),
              ),
            ),
          ),
          Expanded(child: _body()),
        ],
      );

  Widget _body() => switch (conditions) {
        RegularEventConditionsLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
        RegularEventConditionsFailed(:final message) => AppMessage(
            icon: Icons.error_outline,
            title: 'common.unknownError'.tr(),
            subtitle: message.isEmpty ? null : message,
            actionLabel: 'common.retry'.tr(),
            onAction: onRetry,
          ),
        RegularEventConditionsReady(:final conditions) => conditions.isEmpty
            ? const AppMessage(
                icon: Icons.rule_folder_outlined,
                title: 'Условий пока нет',
              )
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 16),
                itemCount: conditions.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _ConditionCard(
                  conditions[index],
                  passwordFor: passwordFor,
                ),
              ),
      };
}

/// Картка однієї умови: людиночитний опис (або технічні коди).
class _ConditionCard extends StatelessWidget {
  const _ConditionCard(this.condition, {required this.passwordFor});

  final Condition condition;
  final String? Function(String name) passwordFor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description = condition.description(passwordFor);
    final text = description.isEmpty
        ? '${condition.caseValue} → ${condition.action}'
        : description;

    return Container(
      key: ValueKey(condition.id),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Text(text, style: theme.textTheme.bodyMedium),
    );
  }
}

/// Один рядок «іконка + текст».
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.outline),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: theme.textTheme.labelSmall),
        ),
      ],
    );
  }
}
