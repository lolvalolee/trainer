import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/encryption_key.dart';
import '../../../../utils/cryptojs_aes.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/decrypt_key_dialog.dart';
import '../../../../widgets/app_core/keys_multi_select.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../cubits/habits/habits_cubit.dart';

/// Форма створення привычки: назва (з шифруванням) і кількість на день.
///
/// Зберігає сама: по «Зберегти» шифрує назву вибраними ключами, кличе кубіт,
/// при успіху закривається. Шифрування — така сама механіка, як у формах
/// вправи, записки й произвольной форми (вибір ключів + пароль).
class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key});

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final HabitsCubit _cubit = Modular.get<HabitsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  final TextEditingController _name = TextEditingController();
  final TextEditingController _count = TextEditingController();

  /// Вибрані ключі — списком, бо важливий порядок шифрування.
  final List<int> _selectedKeys = [];

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _keysCubit.load();
  }

  @override
  void dispose() {
    _name.dispose();
    _count.dispose();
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
    // Порожнє поле — `countPerDay` лишається `null` (не задаємо значення).
    final rawCount = _count.text.trim();
    final countPerDay = rawCount.isEmpty ? null : int.tryParse(rawCount);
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
    final ok = await _cubit.add(
      value: _encrypt(name, keys),
      keys: keys,
      countPerDay: countPerDay,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('habits.created'.tr());
      Navigator.of(context).pop();
    } else {
      AppNotice.error('habits.createError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'habits.createTitle'.tr(),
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
                      textInputAction: TextInputAction.next,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'habits.name'.tr(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Ключі — завжди одразу під полем, яке можна зашифрувати.
                    KeysMultiSelect(
                      cubit: _keysCubit,
                      selected: _selectedKeys,
                      onToggle: _toggleKey,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _count,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: 'habits.countPerDay'.tr(),
                      ),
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
