import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/encryption_key.dart';
import '../../../../domain/models/related_object.dart';
import '../../../../domain/models/tag.dart';
import '../../../../resources/constants.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/decrypt_key_dialog.dart';
import '../../../../widgets/app_core/keys_multi_select.dart';
import '../../../../widgets/app_core/tags_multi_select.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../cubits/notes/notes_cubit.dart';

/// Форма створення записки: текст (з шифруванням) і теги.
///
/// Зберігає сама: по «Зберегти» шифрує текст вибраними ключами, кличе кубіт,
/// при успіху закривається. Шифрування — така сама механіка, як у формах
/// вправи й тренування (вибір ключів + пароль).
///
/// [related] — необовʼязковий обʼєкт, до якого привʼязуємо коментар (напр.
/// тренування, коли форму відкрили зі списку). Якщо заданий — показуємо «на що
/// коментар» і шлемо `object_id` + `content_type_id`.
class NoteCreateScreen extends StatefulWidget {
  const NoteCreateScreen({super.key, this.related});

  final RelatedObject? related;

  @override
  State<NoteCreateScreen> createState() => _NoteCreateScreenState();
}

class _NoteCreateScreenState extends State<NoteCreateScreen> {
  final NotesCubit _cubit = Modular.get<NotesCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  final TextEditingController _text = TextEditingController();

  /// Вибрані ключі — списком, бо важливий порядок шифрування.
  final List<int> _selectedKeys = [];

  /// Вибрані теги — назвами (сервер сам створює відсутні).
  final List<String> _tags = [];

  /// Наявні теги для підказок.
  List<String> _suggestions = const [];

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _keysCubit.load();
    _loadTags();
  }

  Future<void> _loadTags() async {
    final tags = await _cubit.loadTags();
    if (!mounted) return;
    setState(() => _suggestions = [for (final Tag tag in tags) tag.name]);
  }

  @override
  void dispose() {
    _text.dispose();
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

  /// Шифрує текст паролями вибраних ключів — по черзі, у порядку вибору.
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
    final text = _text.text.trim();
    if (text.isEmpty || _saving) return;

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
    final ok = await _cubit.add(
      value: _encrypt(text, keys),
      keys: keys,
      tags: _tags,
      related: widget.related,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('notes.created'.tr());
      Navigator.of(context).pop();
    } else {
      AppNotice.error('notes.createError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'notes.createTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // До чого коментар — показуємо, лише якщо ціль передано.
                    if (widget.related case final related?) ...[
                      _RelatedBanner(title: related.title),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: _text,
                      autofocus: true,
                      maxLines: null,
                      minLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'notes.text'.tr(),
                        border: const OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TagsMultiSelect(
                      label: 'notes.tags'.tr(),
                      selected: _tags,
                      suggestions: _suggestions,
                      onAdd: (name) => setState(() => _tags.add(name)),
                      onRemove: (name) => setState(() => _tags.remove(name)),
                    ),
                    const SizedBox(height: 16),
                    KeysMultiSelect(
                      cubit: _keysCubit,
                      selected: _selectedKeys,
                      onToggle: _toggleKey,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Кнопка збереження — спільна, внизу.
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

/// Плашка «до чого коментар» — показує заголовок цільового обʼєкта.
class _RelatedBanner extends StatelessWidget {
  const _RelatedBanner({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(cardRadius),
      ),
      child: Row(
        children: [
          Icon(Icons.link, size: 20, color: theme.colorScheme.outline),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
