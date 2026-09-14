import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/encryption_key.dart';
import '../../../../resources/constants.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/encryption_keys_cubit.dart';
import '../../encryption_keys_routes_config.dart';

/// CRUD-екран ключів шифрування: список, додавання, видалення.
///
/// Редагування не передбачено. Після додавання чи видалення кубіт сам
/// перечитує список, тож екран лише малює стан і кличе методи кубіта.
class EncryptionKeysScreen extends StatefulWidget {
  const EncryptionKeysScreen({super.key});

  @override
  State<EncryptionKeysScreen> createState() => _EncryptionKeysScreenState();
}

class _EncryptionKeysScreenState extends State<EncryptionKeysScreen> {
  final EncryptionKeysCubit _cubit = Modular.get<EncryptionKeysCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  Future<void> _openCreateForm() async {
    await Modular.to.pushNamed(EncryptionKeyFormRoute().path());
    // Форма могла додати ключ — перечитуємо список, щоб він був актуальний.
    if (mounted) _cubit.load();
  }

  /// Просить ввести ключ і пробує розшифрувати ним `check_phrase`.
  ///
  /// Діалог закривається лише на успіху. Якщо ключ не підійшов (або фрази
  /// немає) — лишаємо вікно відкритим і показуємо помилку прямо в ньому.
  Future<void> _decryptKey(EncryptionKey key) async {
    final phrase = key.checkPhrase;
    if (phrase == null || phrase.isEmpty) return;

    await showDialog<void>(
      context: context,
      builder: (context) => _DecryptDialog(cipherText: phrase),
    );
  }

  Future<void> _confirmDelete(EncryptionKey key) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('encryptionKeys.deleteTitle'.tr()),
        content: Text('encryptionKeys.deleteQuestion'.tr(args: [key.name])),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await _cubit.delete(key.id);
    if (!ok) _showError();
  }

  void _showError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('common.unknownError'.tr())),
    );
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'encryptionKeys.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreateForm,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<EncryptionKeysCubit, EncryptionKeysState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            EncryptionKeysLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            EncryptionKeysFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            EncryptionKeysReady(:final keys) => keys.isEmpty
                ? AppMessage(
                    icon: Icons.vpn_key_outlined,
                    title: 'encryptionKeys.empty'.tr(),
                  )
                : _KeysList(
                    keys: keys,
                    onDelete: _confirmDelete,
                    onDecrypt: _decryptKey,
                  ),
          },
        ),
      );
}

/// Список ключів: рядок з назвою та кнопками розшифрування й видалення.
class _KeysList extends StatelessWidget {
  const _KeysList({
    required this.keys,
    required this.onDelete,
    required this.onDecrypt,
  });

  final List<EncryptionKey> keys;
  final ValueChanged<EncryptionKey> onDelete;
  final ValueChanged<EncryptionKey> onDecrypt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: keys.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final key = keys[index];
        return Container(
          key: ValueKey(key.id),
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      key.name.isEmpty ? 'common.noName'.tr() : key.name,
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (key.checkPhrase != null && key.checkPhrase!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          key.checkPhrase!,
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.lock_open),
                tooltip: 'encryptionKeys.decrypt'.tr(),
                onPressed: () => onDecrypt(key),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'common.delete'.tr(),
                color: theme.colorScheme.error,
                onPressed: () => onDelete(key),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Модальне вікно розшифрування: просить ключ і пробує ним розшифрувати фразу.
///
/// Закривається лише тоді, коли розшифрування вдалося. Інакше показує помилку
/// й лишається відкритим, щоб можна було спробувати інший ключ.
class _DecryptDialog extends StatefulWidget {
  const _DecryptDialog({required this.cipherText});

  /// Зашифрована `check_phrase`.
  final String cipherText;

  @override
  State<_DecryptDialog> createState() => _DecryptDialogState();
}

class _DecryptDialogState extends State<_DecryptDialog> {
  final _key = TextEditingController();
  bool _wrongKey = false;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  void _tryDecrypt() {
    try {
      CryptoJsAes.decrypt(widget.cipherText, _key.text);
      // Вдалося — закриваємо вікно.
      Navigator.of(context).pop();
    } catch (_) {
      // Невірний ключ або пошкоджений рядок — лишаємо вікно, показуємо помилку.
      setState(() => _wrongKey = true);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('encryptionKeys.decryptTitle'.tr()),
        content: TextField(
          controller: _key,
          autofocus: true,
          onSubmitted: (_) => _tryDecrypt(),
          decoration: InputDecoration(
            labelText: 'encryptionKeys.key'.tr(),
            errorText: _wrongKey ? 'encryptionKeys.decryptFailed'.tr() : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: _tryDecrypt,
            child: Text('common.ok'.tr()),
          ),
        ],
      );
}


