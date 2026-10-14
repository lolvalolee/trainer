import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/script.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/scripts/scripts_cubit.dart';

/// Список скриптів-обробників: показуємо лише назви.
class ScriptsScreen extends StatefulWidget {
  const ScriptsScreen({super.key});

  @override
  State<ScriptsScreen> createState() => _ScriptsScreenState();
}

class _ScriptsScreenState extends State<ScriptsScreen> {
  final ScriptsCubit _cubit = Modular.get<ScriptsCubit>();

  @override
  void initState() {
    super.initState();
    // Якщо дані вже завантажені — не дублюємо запит.
    if (_cubit.state is! ScriptsReady) _cubit.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'scripts.title'.tr(),
        child: BlocBuilder<ScriptsCubit, ScriptsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ScriptsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ScriptsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            ScriptsReady(:final scripts) => scripts.isEmpty
                ? AppMessage(
                    icon: Icons.code_off,
                    title: 'scripts.empty'.tr(),
                  )
                : _ScriptsList(scripts: scripts),
          },
        ),
      );
}

/// Список назв скриптів.
class _ScriptsList extends StatelessWidget {
  const _ScriptsList({required this.scripts});

  final List<Script> scripts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: scripts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final script = scripts[index];
        return Container(
          key: ValueKey(script.id),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Row(
            children: [
              Icon(Icons.code, color: theme.colorScheme.outline),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  script.name.isEmpty ? 'common.noName'.tr() : script.name,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
