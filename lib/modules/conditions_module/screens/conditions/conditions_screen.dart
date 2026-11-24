import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/condition.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../cubits/conditions_cubit.dart';

/// An overview of every condition (`GET /api/condition/`).
///
/// It shows the rules of all sections in one list: the linked object's name,
/// the human-readable description of the rule and the technical tags
/// (section / event / action) — so it is clear what exactly is configured.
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

  /// The condition action dialog. There is one action for now — delete.
  Future<void> _openActions(Condition condition) async {
    final delete = await showActionsDialog<bool>(
      context,
      actions: [
        DialogAction(
          label: 'common.delete'.tr(),
          icon: Icons.delete_outline,
          destructive: true,
          value: true,
        ),
      ],
    );
    if (delete != true || !mounted) return;

    final ok = await _cubit.delete(condition.id);
    if (!mounted) return;
    // The error text is the server's own (`detail`); no wording of our own.
    // Success is not announced: the condition simply disappears from the list.
    if (!ok) {
      final error = _cubit.takeError();
      if (error != null) AppNotice.error(error);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'conditions.title'.tr(),
        child: BlocBuilder<ConditionsCubit, ConditionsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ConditionsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ConditionsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.error'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            ConditionsReady(:final conditions) => conditions.isEmpty
                ? AppMessage(
                    icon: Icons.rule_outlined,
                    title: 'conditions.empty'.tr(),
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

/// One rule card.
class _ConditionCard extends StatelessWidget {
  const _ConditionCard({
    required this.condition,
    required this.passwordFor,
    required this.onActions,
  });

  final Condition condition;
  final String? Function(String name) passwordFor;

  /// Opens the action dialog; it holds the delete only, for now.
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final description =
        condition.description(passwordFor).trim();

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
                  child: DecipheredText(
                    value: condition.objectName,
                    style: theme.textTheme.titleMedium,
                    emptyText: 'conditions.objectFallback'
                        .tr(args: ['${condition.objectId ?? '?'}']),
                  ),
                ),
                Text(
                  '#${condition.id}',
                  style: theme.textTheme.labelSmall,
                ),
                // The action icon opens the condition action dialog.
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'common.settings'.tr(),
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

  /// A technical tag; empty values are not shown.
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
