import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/script.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/scripts/scripts_cubit.dart';
import '../../scripts_routes_config.dart';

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

  /// Відкриває модальне вікно дій над скриптом (по центру екрана).
  Future<void> _openActions(Script script) async {
    final action = await showDialog<_ScriptAction>(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.play_arrow),
                title: const Text('Запустить'),
                onTap: () => Navigator.of(context).pop(_ScriptAction.execute),
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: theme.colorScheme.error),
                title: Text(
                  'Удалить',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () => Navigator.of(context).pop(_ScriptAction.delete),
              ),
            ],
          ),
        );
      },
    );
    if (action == null || !mounted) return;

    switch (action) {
      case _ScriptAction.execute:
        await _execute(script);
      case _ScriptAction.delete:
        await _delete(script);
    }
  }

  /// Запускає скрипт [script].
  Future<void> _execute(Script script) async {
    final ok = await _cubit.execute(script.id);
    if (!mounted) return;
    if (ok) {
      AppNotice.success('Скрипт запущено');
    } else {
      _showError();
    }
  }

  /// Видаляє скрипт [script].
  Future<void> _delete(Script script) async {
    final ok = await _cubit.delete(script.id);
    if (!mounted) return;
    if (ok) {
      AppNotice.success('Видалено');
    } else {
      _showError();
    }
  }

  /// Показує текст останньої помилки — той, що повернув сервер (`detail`).
  void _showError() {
    final error = _cubit.takeError();
    if (error != null) AppNotice.error(error);
  }

  /// Відкриває форму створення обробника. Список оновить сам кубіт.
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
                title: 'Помилка',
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

/// Список назв скриптів.
class _ScriptsList extends StatelessWidget {
  const _ScriptsList({required this.scripts, required this.onActions});

  final List<Script> scripts;

  /// Відкрити модальне вікно дій над скриптом (шестерёнка).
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
              // Дії над скриптом: модальне вікно з кнопками.
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Налаштування',
                onPressed: () => onActions(script),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Дії над скриптом з модального вікна.
enum _ScriptAction { execute, delete }

