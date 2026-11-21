import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/key_vault_repository.dart';
import '../../domain/models/encryption_key.dart';
import '../../domain/models/localized_value.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import 'decrypt_key_dialog.dart';

/// Текст зашифрованого поля, який сам оновлюється після введення пароля.
///
/// Показує `value.deciphered(...)`: розшифрований текст, а якщо пароля немає —
/// заглушку `"not decrypted"`. Коли користувач уводить пароль,
/// [KeyVaultRepository] повідомляє слухачів, і **лише цей** текст
/// перебудовується: екран цілком перемальовувати не треба.
///
/// Чому не через `EncryptionKeysCubit`: кубіт знає тільки список ключів
/// (`id`, назва, контрольна фраза) і на введення пароля не емітить нічого.
/// Паролі живуть у [KeyVaultRepository] — він і є джерелом подій.
///
/// Коли пароля немає, поруч із заглушкою показується іконка замка — **окрема**
/// кнопка вводу пароля ([DecryptKeyDialog]). Після успіху текст перебудовується
/// на місці, із екрана йти не треба.
///
/// Сам текст лишається некликабельним: якщо батько обгорнув його в посилання
/// (рядок списку, що веде на екран перегляду), тап по тексту має робити те, що
/// робить посилання, а не відкривати модалку.
///
/// ```dart
/// DecipheredText(value: reward.name, style: theme.textTheme.bodyMedium)
/// ```
class DecipheredText extends StatefulWidget {
  const DecipheredText({
    super.key,
    required this.value,
    this.style,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.emptyText,
    this.textKey,
  });

  /// Значення з моделі: `name`, `title`, `description` — усе, що
  /// [LocalizedValue].
  final LocalizedValue value;

  /// Стиль тексту. `null` — бере [`DefaultTextStyle`] батька.
  final TextStyle? style;

  /// Скільки рядків показувати; `null` — скільки влізе.
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;

  /// Що показати, якщо розшифрований текст порожній (наприклад `common.noName`).
  /// `null` — показати порожній рядок як є.
  final String? emptyText;

  /// Ключ для самого `Text` (пошук у тестах і `find.text`).
  final Key? textKey;

  @override
  State<DecipheredText> createState() => _DecipheredTextState();
}

class _DecipheredTextState extends State<DecipheredText> {
  /// Заглушка для значення без пароля — те саме, що дає `deciphered`.
  static const String _placeholder = 'not decrypted';

  late final KeyVaultRepository _vault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    _vault.addListener(_onPasswordsChanged);
  }

  @override
  void dispose() {
    _vault.removeListener(_onPasswordsChanged);
    super.dispose();
  }

  /// Пароль ввели або стерли — перерахувати цей текст.
  ///
  /// Порожній `setState` перебудовує лише цей елемент; `deciphered` віддасть
  /// готове з кеша, тож зайвого AES не буде.
  void _onPasswordsChanged() {
    if (mounted) setState(() {});
  }

  /// Перший ключ, пароля для якого немає. `null` — паролі є для всіх.
  String? get _missingPasswordKey {
    for (final name in widget.value.keys ?? const <String>[]) {
      final password = _vault.passwordFor(name);
      if (password == null || password.isEmpty) return name;
    }
    return null;
  }

  /// Просить пароль для ключа, якого бракує.
  ///
  /// Контрольна фраза береться зі списку ключів ([EncryptionKeysCubit]);
  /// без неї перевірити пароль неможливо — тоді нічого не робимо.
  Future<void> _askPassword(String keyName) async {
    final keysCubit = Modular.tryGet<EncryptionKeysCubit>();
    final state = keysCubit?.state;
    if (state is! EncryptionKeysReady) return;

    EncryptionKey? key;
    for (final candidate in state.keys) {
      if (candidate.name == keyName) {
        key = candidate;
        break;
      }
    }
    final phrase = key?.checkPhrase;
    if (key == null || phrase == null || phrase.isEmpty || !mounted) return;

    final password = await showDialog<String>(
      context: context,
      builder: (context) => DecryptKeyDialog(
        cipherText: phrase,
        initialKey: _vault.passwordFor(key!.name),
      ),
    );
    if (password == null) return;
    // Сховище повідомить слухачів — текст перебудується сам.
    await _vault.save(key.name, password);
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.value.deciphered(_vault.passwordFor);
    final empty = widget.emptyText;
    final shown = text.trim().isEmpty && empty != null ? empty : text;

    final content = Text(
      shown,
      key: widget.textKey,
      style: widget.style,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
      textAlign: widget.textAlign,
    );

    // Текст лишається некликабельним: тап по ньому робить те, що зробив
    // батько (рядок списку веде на екран перегляду).
    final missingKey = text == _placeholder ? _missingPasswordKey : null;
    if (missingKey == null) return content;

    // Замок — окрема кнопка вводу пароля, поруч із заглушкою.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: content),
        const SizedBox(width: 4),
        IconButton(
          icon: const Icon(Icons.lock_outline, size: 18),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          visualDensity: VisualDensity.compact,
          tooltip: 'encryptionKeys.decryptTitle'.tr(),
          onPressed: () => _askPassword(missingKey),
        ),
      ],
    );
  }
}
