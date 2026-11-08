import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/api_key.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../api_keys_routes_config.dart';
import '../../cubits/api_keys_cubit.dart';

/// Список API-ключів (`GET /api/key/`).
///
/// Можна створити новий ключ (кнопка «Додати») і видалити наявний через
/// шестерінку в картці; редагування створеного ключа не передбачене.
class ApiKeysScreen extends StatefulWidget {
  const ApiKeysScreen({super.key});

  @override
  State<ApiKeysScreen> createState() => _ApiKeysScreenState();
}

class _ApiKeysScreenState extends State<ApiKeysScreen> {
  final ApiKeysCubit _cubit = Modular.get<ApiKeysCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  /// Модальне вікно дій над ключем. Поки одна дія — «Удалить».
  Future<void> _openActions(ApiKey apiKey) async {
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

    final ok = await _cubit.delete(apiKey.id);
    if (!mounted) return;
    // Текст помилки — той, що повернув сервер (`detail`).
    if (!ok) {
      final error = _cubit.takeError();
      if (error != null) AppNotice.error(error);
    }
  }

  /// Відкриває форму створення; після повернення перечитує список.
  Future<void> _openCreateForm() async {
    await Modular.to.pushNamed(ApiKeyFormRoute().path());
    if (mounted) _cubit.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'API ключі',
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreateForm,
          icon: const Icon(Icons.add),
          label: const Text('Додати'),
        ),
        child: BlocBuilder<ApiKeysCubit, ApiKeysState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ApiKeysLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ApiKeysFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'Помилка',
                subtitle: message,
                actionLabel: 'Повторити',
                onAction: _cubit.load,
              ),
            ApiKeysReady(:final keys) => keys.isEmpty
                ? const AppMessage(
                    icon: Icons.key_outlined,
                    title: 'API-ключів поки немає',
                  )
                : RefreshIndicator(
                    onRefresh: _cubit.load,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      itemCount: keys.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) => _ApiKeyCard(
                        apiKey: keys[index],
                        onActions: () => _openActions(keys[index]),
                      ),
                    ),
                  ),
          },
        ),
      );
}

/// Картка одного ключа: назва, значення й шестерінка дій.
class _ApiKeyCard extends StatelessWidget {
  const _ApiKeyCard({required this.apiKey, required this.onActions});

  final ApiKey apiKey;

  /// Відкриває модальне вікно дій; поки в ньому лише «Удалить».
  final VoidCallback onActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.key_outlined, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    apiKey.name.isEmpty ? 'Без назви' : apiKey.name,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Налаштування',
                  onPressed: onActions,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText(
              apiKey.key,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: apiKey.key));
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ключ скопійовано')),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Копіювати'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
