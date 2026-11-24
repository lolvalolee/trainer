import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/api_key.dart';
import '../../../../widgets/app_core/actions_dialog.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../api_keys_routes_config.dart';
import '../../cubits/api_keys_cubit.dart';

/// The API key list (`GET /api/key/`).
///
/// A new key can be created (the add button) and an existing one deleted from
/// the card's action icon; editing a created key is not supported.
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

  /// The key action dialog. There is one action for now — delete.
  Future<void> _openActions(ApiKey apiKey) async {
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

    final ok = await _cubit.delete(apiKey.id);
    if (!mounted) return;
    // The error text is the server's own (`detail`).
    if (!ok) {
      final error = _cubit.takeError();
      if (error != null) AppNotice.error(error);
    }
  }

  /// Opens the creation form (which reloads the list on its way back).
  Future<void> _openCreateForm() async {
    await Modular.to.pushNamed(ApiKeyFormRoute().path());
    if (mounted) _cubit.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'apiKeys.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreateForm,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<ApiKeysCubit, ApiKeysState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            ApiKeysLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            ApiKeysFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.error'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            ApiKeysReady(:final keys) => keys.isEmpty
                ? AppMessage(
                    icon: Icons.key_outlined,
                    title: 'apiKeys.empty'.tr(),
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

/// One key card: the name, the value and the action icon.
class _ApiKeyCard extends StatelessWidget {
  const _ApiKeyCard({required this.apiKey, required this.onActions});

  final ApiKey apiKey;

  /// Opens the action dialog; it holds the delete only, for now.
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
                    apiKey.name.isEmpty ? 'common.noName'.tr() : apiKey.name,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'common.settings'.tr(),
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
                    SnackBar(content: Text('apiKeys.copied'.tr())),
                  );
                },
                icon: const Icon(Icons.copy, size: 18),
                label: Text('apiKeys.copy'.tr()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
