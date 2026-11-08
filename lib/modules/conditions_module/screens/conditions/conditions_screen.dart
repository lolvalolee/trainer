import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/conditions_cubit.dart';

/// Огляд усіх умов (`GET /api/condition/`).
///
/// Показує правила з усіх секцій одним списком: назву привʼязаного обʼєкта,
/// людяний опис правила й технічні теги (секція / подія / дія) — щоб було
/// видно, що саме налаштовано.
class ConditionsScreen extends StatefulWidget {
  const ConditionsScreen({super.key});

  @override
  State<ConditionsScreen> createState() => _ConditionsScreenState();
}

class _ConditionsScreenState extends State<ConditionsScreen> {
  final ConditionsCubit _cubit = Modular.get<ConditionsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Модальне вікно дій над умовою. Поки одна дія — «Удалить».
  Future<void> _openActions(Condition condition) async {
    final delete = await showDialog<bool>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading:
                    Icon(Icons.delete_outline, color: theme.colorScheme.error),
                title: Text(
                  'Удалить',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop(true),
              ),
            ],
          ),
        );
      },
    );
    if (delete != true || !mounted) return;

    final ok = await _cubit.delete(condition.id);
    if (!mounted) return;
    // Текст помилки — той, що повернув сервер (`detail`), своїх фраз не
    // вигадуємо. Успіх окремо не озвучуємо: умова просто зникає зі списку.
    if (!ok) {
      final error = _cubit.takeError();
      if (error != null) AppNotice.error(error);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Условия',
        child: BlocBuilder<ConditionsCubit, ConditionsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ConditionsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ConditionsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'Помилка',
                subtitle: message,
                actionLabel: 'Повторити',
                onAction: _cubit.load,
              ),
            ConditionsReady(:final conditions) => conditions.isEmpty
                ? const AppMessage(
                    icon: Icons.rule_outlined,
                    title: 'Умов поки немає',
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: conditions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _ConditionCard(
                        condition: conditions[index],
                        passwordFor: _keyVault.passwordFor,
                        onActions: () => _openActions(conditions[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// Картка одного правила.
class _ConditionCard extends StatelessWidget {
  const _ConditionCard({
    required this.condition,
    required this.passwordFor,
    required this.onActions,
  });

  final Condition condition;
  final String? Function(String name) passwordFor;

  /// Відкриває модальне вікно дій; поки в ньому лише «Удалить».
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description =
        condition.description(passwordFor).trim();
    final title = condition.objectName.deciphered(passwordFor);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.rule_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title.isEmpty ? 'Обʼєкт #${condition.objectId ?? '?'}' : title,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  '#${condition.id}',
                  style: theme.textTheme.labelSmall,
                ),
                // Шестерінка — модальне вікно дій над умовою.
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Налаштування',
                  onPressed: onActions,
                ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(description, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _tag(condition.section),
                _tag(condition.caseValue),
                _tag(condition.action),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Технічний тег; порожні значення не показуємо.
  Widget _tag(String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Chip(
      label: Text(value, style: const TextStyle(fontSize: 11)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      padding: EdgeInsets.zero,
    );
  }
}
