import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/custom_form.dart';
import '../../../../domain/models/encryption_key.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/custom_form_item_row.dart';
import '../../../../widgets/app_core/decrypt_key_dialog.dart';
import '../../../../widgets/app_core/keys_multi_select.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../cubits/custom_forms/custom_forms_cubit.dart';

/// Екран створення произвольной форми.
///
/// Повторює логіку форми вправи: назва (з вибором ключів і шифруванням) та
/// список визначень полів. Зберігає сама, при успіху закривається.
class CustomFormCreateScreen extends StatefulWidget {
  const CustomFormCreateScreen({super.key});

  @override
  State<CustomFormCreateScreen> createState() => _CustomFormCreateScreenState();
}

class _CustomFormCreateScreenState extends State<CustomFormCreateScreen> {
  final CustomFormsCubit _cubit = Modular.get<CustomFormsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  final TextEditingController _name = TextEditingController();

  /// Вибрані ключі — **списком**, бо важливий порядок вибору.
  final List<int> _selectedKeys = [];

  /// Поля форми з унікальним id для стабільних ключів у списку.
  final List<_ItemEntry> _items = [];
  int _nextItemId = 0;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _keysCubit.load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Обробляє вибір ключа: нерасшифрований спершу проводить через вікно.
  Future<void> _toggleKey(EncryptionKey key) async {
    if (_selectedKeys.contains(key.id)) {
      setState(() => _selectedKeys.remove(key.id));
      return;
    }

    if (_keyVault.passwordFor(key.name) == null) {
      final ok = await _decrypt(key);
      if (!ok || !mounted) return;
    }
    setState(() => _selectedKeys.add(key.id));
  }

  Future<bool> _decrypt(EncryptionKey key) async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => DecryptKeyDialog(
        cipherText: key.checkPhrase ?? '',
        initialKey: _keyVault.passwordFor(key.name),
      ),
    );
    if (password == null) return false;
    await _keyVault.save(key.name, password);
    return true;
  }

  /// Шифрує назву паролями вибраних ключів — по черзі, у порядку вибору.
  String _encrypt(String value, List<String> keys) {
    var result = value;
    for (final name in keys) {
      final password = _keyVault.passwordFor(name);
      if (password == null || password.isEmpty) continue;
      result = CryptoJsAes.encrypt(result, password);
    }
    return result;
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty || _saving) return;

    final state = _keysCubit.state;
    final byId = state is EncryptionKeysReady
        ? {for (final key in state.keys) key.id: key.name}
        : const <int, String>{};
    final keys = [
      for (final id in _selectedKeys)
        if (byId[id] case final keyName?) keyName,
    ];

    // Беручи лише заповнені визначення полів.
    final items = [
      for (final entry in _items)
        if (entry.item.name.trim().isNotEmpty) entry.item,
    ];

    setState(() => _saving = true);
    final ok = await _cubit.add(
      value: _encrypt(name, keys),
      keys: keys,
      items: items,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('common.unknownError'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'customForms.createTitle'.tr(),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _name,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(labelText: 'customForms.name'.tr()),
              ),
              const SizedBox(height: 16),
              KeysMultiSelect(
                cubit: _keysCubit,
                selected: _selectedKeys,
                onToggle: _toggleKey,
              ),
              const SizedBox(height: 16),
              _ItemsEditor(
                entries: _items,
                onChanged: (index, item) => setState(
                  () => _items[index] =
                      _items[index].copyWith(item: item),
                ),
                onAdd: () => setState(
                  () => _items.add(
                    _ItemEntry(_nextItemId++, const CustomFormItem()),
                  ),
                ),
                onRemove: (index) => setState(() => _items.removeAt(index)),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text('common.save'.tr()),
                ),
              ),
            ],
          ),
        ),
      );
}

/// Визначення поля з унікальним id для стабільного ключа у списку.
class _ItemEntry {
  const _ItemEntry(this.uid, this.item);

  final int uid;
  final CustomFormItem item;

  _ItemEntry copyWith({CustomFormItem? item}) =>
      _ItemEntry(uid, item ?? this.item);
}

/// Редактор визначень полів форми.
class _ItemsEditor extends StatelessWidget {
  const _ItemsEditor({
    required this.entries,
    required this.onChanged,
    required this.onAdd,
    required this.onRemove,
  });

  final List<_ItemEntry> entries;
  final void Function(int index, CustomFormItem item) onChanged;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'customForms.items'.tr(),
              style: Theme.of(context).textTheme.labelSmall,
            ),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              tooltip: 'common.add'.tr(),
              onPressed: onAdd,
            ),
          ],
        ),
        for (var i = 0; i < entries.length; i++)
          CustomFormItemRow(
            key: ValueKey(entries[i].uid),
            item: entries[i].item,
            onChanged: (item) => onChanged(i, item),
            onRemove: () => onRemove(i),
          ),
      ],
    );
  }
}
