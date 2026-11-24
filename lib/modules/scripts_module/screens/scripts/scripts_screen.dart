import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/script.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/scripts/scripts_cubit.dart';
import '../../scripts_routes_config.dart';

/// The list of script handlers: names only.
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
    // When the data is already loaded the request is not repeated.
    if (_cubit.state is! ScriptsReady) _cubit.load();
  }

  /// Opens the action dialog for a script (centred on the screen).
  Future<void> _openActions(Script script) async {
    final action = await showActionsDialog<_ScriptAction>(
      context,
      actions: [
        DialogAction(
          label: 'scripts.run'.tr(),
          icon: Icons.play_arrow,
          value: _ScriptAction.execute,
        ),
        DialogAction(
          label: 'common.delete'.tr(),
          icon: Icons.delete_outline,
          destructive: true,
          value: _ScriptAction.delete,
        ),
      ],
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _ScriptAction.execute:
        await _execute(script);
      case _ScriptAction.delete:
        await _delete(script);
    }
  }

  /// Runs the script [script].
  Future<void> _execute(Script script) async {
    final ok = await _cubit.execute(script.id);
    if (!mounted) return;
    if (ok) {
      AppNotice.success('scripts.started'.tr());
    } else {
      _showError();
    }
  }

  /// Deletes the script [script].
  Future<void> _delete(Script script) async {
    final ok = await _cubit.delete(script.id);
    if (!mounted) return;
    if (ok) {
      AppNotice.success('common.deleted'.tr());
    } else {
      _showError();
    }
  }

  /// Shows the last error text — the server's own (`detail`).
  void _showError() {
    final error = _cubit.takeError();
    if (error != null) AppNotice.error(error);
  }

  /// Opens the handler creation form. The cubit reloads the list itself.
  Future<void> _openCreate() async {
    await Modular.to.pushNamed(ScriptCreateRoute().path());
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'scripts.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<ScriptsCubit, ScriptsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ScriptsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ScriptsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.error'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            ScriptsReady(:final scripts) => scripts.isEmpty
                ? AppMessage(
                    icon: Icons.code_off,
                    title: 'scripts.empty'.tr(),
                  )
                : _ScriptsList(scripts: scripts, onActions: _openActions),
          },
        ),
      );
}

/// The list of script names.
class _ScriptsList extends StatelessWidget {
  const _ScriptsList({required this.scripts, required this.onActions});

  final List<Script> scripts;

  /// Open the action dialog for a script.
  final ValueChanged<Script> onActions;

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
              // The script's actions: a dialog with buttons.
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'common.settings'.tr(),
                onPressed: () => onActions(script),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The actions available for a script from the dialog.
enum _ScriptAction { execute, delete }

