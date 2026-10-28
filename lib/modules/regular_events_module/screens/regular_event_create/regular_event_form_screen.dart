import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/encryption_key.dart';
import '../../../../domain/models/regular_event.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/decrypt_key_dialog.dart';
import '../../../../widgets/app_core/keys_multi_select.dart';
import '../../../../widgets/app_core/tags_multi_select.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../cubits/regular_events/regular_events_cubit.dart';

/// Форма регулярної події — створення або редагування.
///
/// Назва (з шифруванням, як у привычок/вправ), теги й ознака «публічна».
/// Якщо передано [event] — це режим редагування: поля заповнюються з події,
/// а «Зберегти» робить `PATCH`. Інакше — створення (`POST`).
class RegularEventFormScreen extends StatefulWidget {
  const RegularEventFormScreen({super.key, this.event});

  /// Подія для редагування; `null` — режим створення.
  final RegularEvent? event;

  @override
  State<RegularEventFormScreen> createState() => _RegularEventFormScreenState();
}

class _RegularEventFormScreenState extends State<RegularEventFormScreen> {
  final RegularEventsCubit _cubit = Modular.get<RegularEventsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  final TextEditingController _name = TextEditingController();

  /// Вибрані ключі — списком, бо важливий порядок шифрування.
  final List<int> _selectedKeys = [];

  /// вибрані назви тегів.
  final List<String> _tags = [];

  /// Наявні теги — для підказок у мультиселекті.
  List<String> _tagSuggestions = const [];

  bool _public = false;
  bool _saving = false;

  /// Режим редагування (передано [widget.event]).
  bool get _isEdit => widget.event != null;

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    if (event != null) {
      // Режим редагування: заповнюємо поля з події.
      _name.text = event.name.deciphered(_keyVault.passwordFor);
      _tags.addAll(event.tags);
      _public = event.public;
    }
    _keysCubit.load();
    _loadTags();
    // Назви ключів відомі — відновлюємо вибір ключів за id.
    final keyNames = widget.event?.name.keys ?? const [];
    if (keyNames.isNotEmpty) _restoreKeys(keyNames);
  }

  /// Відновлює вибір ключів у порядку назв із [keyNames], коли ключі завантажені.
  void _restoreKeys(List<String> keyNames) {
    final state = _keysCubit.state;
    final byName = state is EncryptionKeysReady
        ? {for (final key in state.keys) key.name: key.id}
        : const <String, int>{};
    if (byName.isEmpty) return;
    for (final name in keyNames) {
      if (byName[name] case final id?) _selectedKeys.add(id);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadTags() async {
    final tags = await _cubit.loadTags();
    if (!mounted) return;
    setState(() => _tagSuggestions = [for (final tag in tags) tag.name]);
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

    // Назви вибраних ключів у порядку вибору — саме їх чекає сервер.
    final state = _keysCubit.state;
    final byId = state is EncryptionKeysReady
        ? {for (final key in state.keys) key.id: key.name}
        : const <int, String>{};
    final keys = [
      for (final id in _selectedKeys)
        if (byId[id] case final keyName?) keyName,
    ];

    setState(() => _saving = true);
    final event = widget.event;
    final ok = event == null
        ? await _cubit.add(
            value: _encrypt(name, keys),
            keys: keys,
            tags: _tags,
            public: _public,
          )
        : await _cubit.update(
            id: event.id,
            value: _encrypt(name, keys),
            keys: keys,
            tags: _tags,
            public: _public,
          );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success(
        (event == null ? 'regularEvents.created' : 'regularEvents.updated').tr(),
      );
      Navigator.of(context).pop();
    } else {
      AppNotice.error(
        (event == null ? 'regularEvents.createError' : 'regularEvents.updateError')
            .tr(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: _isEdit ? 'Редагувати подію' : 'regularEvents.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _name,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'regularEvents.name'.tr(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    KeysMultiSelect(
                      cubit: _keysCubit,
                      selected: _selectedKeys,
                      onToggle: _toggleKey,
                    ),
                    const SizedBox(height: 16),
                    TagsMultiSelect(
                      label: 'regularEvents.tags'.tr(),
                      selected: _tags,
                      suggestions: _tagSuggestions,
                      onAdd: (tag) => setState(() => _tags.add(tag)),
                      onRemove: (tag) => setState(() => _tags.remove(tag)),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('regularEvents.public'.tr()),
                      value: _public,
                      onChanged: (value) => setState(() => _public = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 12),
          ],
        ),
      );
}
