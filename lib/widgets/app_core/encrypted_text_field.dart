import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../data/repositories/key_vault_repository.dart';
import '../../domain/models/encryption_key.dart';
import '../../domain/models/localized_value.dart';
import '../../modules/encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../utils/cryptojs_aes.dart';
import 'decrypt_key_dialog.dart';
import 'keys_multi_select.dart';

/// Что произошло с шифрованым полем — то, что форма кладёт в тело запроса.
///
/// Три состояния — ровно те, о которых договорились в AGENTS.md:
/// «не трогали» → поля нет в `PATCH`; «очистили» → `null`; «поменяли» →
/// новый `{value, keys}`.
sealed class EncryptedFieldValue extends Equatable {
  const EncryptedFieldValue();

  @override
  List<Object?> get props => const [];
}

/// Поле не трогали (или оно было недоступно): в тело запроса **не входит**.
class EncryptedValueUnchanged extends EncryptedFieldValue {
  const EncryptedValueUnchanged();
}

/// Поле очистили (после `trim()` — пусто): на сервер уходит `null`.
class EncryptedValueCleared extends EncryptedFieldValue {
  const EncryptedValueCleared();
}

/// Поле изменили: готовый к отправке `{value, keys}`.
class EncryptedValueChanged extends EncryptedFieldValue {
  const EncryptedValueChanged(this.value);

  final LocalizedValue value;

  @override
  List<Object?> get props => [value];
}

/// Шифрованное поле ввода: `TextField` + вибір ключів, всё вместе.
///
/// Одноразово для всех форм — здесь живут **все** правила шифрования из
/// `AGENTS.md`, чтобы формы их не повторяли:
///
/// - ключи восстанавливаются по [value]`.keys` **по загрузке списка ключей**
///   (не в `initState`), в порядке выбора;
/// - если пароля хотя бы для одного ключа нет — поле `disabled`, а заглушка
///   `«not decrypted»` **не кладётся** в контроллер (остаётся пустым);
/// - в [onChanged] приходит [EncryptedFieldValue]: не трогали → `_Unchanged`,
///   очистили → `_Cleared`, поменяли → `_Changed` с зашифрованным значением;
/// - нерасшифрованный ключ в [KeysMultiSelect] — красным.
///
/// Эталон для «шифрованого поля» — этот виджет; форма события и регулярной
/// події используют его и ничего о шифровании не знают.
class EncryptedTextField extends StatefulWidget {
  const EncryptedTextField({
    super.key,
    required this.label,
    this.initialValue,
    this.onChanged,
    this.autofocus = false,
    this.enabled = true,
    this.textCapitalization = TextCapitalization.sentences,
    this.textInputAction,
  });

  /// Підпис поля.
  final String label;

  /// Оригінал з сервера (`value` + `keys`); `null` — створення.
  final LocalizedValue? initialValue;

  /// Вызывается, когда значение поменялось (или его очистили).
  /// В «не трогали» не вызывается вообще.
  final ValueChanged<EncryptedFieldValue>? onChanged;

  final bool autofocus;

  /// Внешний запрет на ввод (напр. форма в режиме `saving`).
  final bool enabled;

  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;

  @override
  State<EncryptedTextField> createState() => _EncryptedTextFieldState();
}

class _EncryptedTextFieldState extends State<EncryptedTextField> {
  final TextEditingController _text = TextEditingController();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  /// Вибрані ключі — списком, бо важливий порядок шифрования.
  final List<int> _selectedKeys = [];

  /// Исходный текст; `null` — ещё не задан (приходим к заполнению из [value])
  /// или его нельзя показать (не расшифровано).
  String? _initialText;

  /// Список ключей уже загружен — тогда можно восстанавливать выбор.
  bool _keysLoaded = false;

  bool get _isEdit => widget.initialValue != null;

  /// Есть ли пароль у ключа [name].
  bool _hasPassword(String name) {
    final password = _keyVault.passwordFor(name);
    return password != null && password.isNotEmpty;
  }

  /// Можно ли редактировать: все ключи значения расшифрованы.
  ///
  /// `true`, если поля ещё не заполнили (создание): там ничего не защищено.
  bool get _canEdit {
    final value = widget.initialValue;
    if (value == null || !value.isEncrypted) return true;
    final keys = value.keys ?? const <String>[];
    for (final name in keys) {
      if (!_hasPassword(name)) return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    // Снимок «что было» — с ним сравниваем в `_emit()`.
    final value = widget.initialValue;
    if (value != null && _canEdit) {
      _initialText = value.deciphered(_keyVault.passwordFor);
      _text.text = _initialText!;
    }

    // Список ключей мог уже прийти раньше — тогда восстанавливаем сразу.
    _keysLoaded = _keysCubit.state is EncryptionKeysReady;
    if (_keysLoaded) _restoreKeysOnReady();

    _keysCubit.load();
    // Не `initState`, а изменение состояния: `load()` асинхронен, и выбор
    // ключей делаем ровно тогда, когда ключи пришли.
    _keysSub = _keysCubit.stream.listen((_) {
      if (!mounted || _keysLoaded) return;
      if (_keysCubit.state is! EncryptionKeysReady) return;
      setState(() {
        _keysLoaded = true;
        _restoreKeysOnReady();
      });
    });
  }

  StreamSubscription<EncryptionKeysState>? _keysSub;

  /// Восстанавливает выбор ключей и текст названия из [widget.initialValue].
  ///
  /// Текст подставляем только если название расшифровано (иначе в поле
  /// попала бы заглушка `«not decrypted»`).
  void _restoreKeysOnReady() {
    final value = widget.initialValue;
    if (value == null) return;

    final state = _keysCubit.state;

    // Вибір ключів — один раз, в порядке `keys`.
    if (_selectedKeys.isEmpty && value.keys?.isNotEmpty == true) {
      if (state is EncryptionKeysReady) {
        final byName = {for (final key in state.keys) key.name: key.id};
        for (final name in value.keys!) {
          final id = byName[name];
          if (id != null) _selectedKeys.add(id);
        }
      }
    }

    if (_initialText == null && _canEdit) {
      _initialText = value.deciphered(_keyVault.passwordFor);
      _text.text = _initialText!;
    }
  }

  @override
  void dispose() {
    _keysSub?.cancel();
    _text.dispose();
    super.dispose();
  }

  /// Сравнивает текст в поле с начальным и собирает результат для формы.
  ///
  /// Если текст не менялся — ничего не сообщаем (поле не идёт в запрос).
  void _emit() {
    final text = _text.text;

    // Создание: начального значения нет и быть не может — значит всё, что
    // ввели, уже новое. Без этой ветки поле при создании молчало бы всегда
    // (`_initialText == null`), и форма уходила бы в сохранение ни с чем.
    if (!_isEdit) {
      if (text.trim().isEmpty) return; // ещё ничего не ввели
      final keys = _keyNames;
      widget.onChanged?.call(
        EncryptedValueChanged(
          LocalizedValue(value: _encrypt(text, keys), keys: keys),
        ),
      );
      return;
    }

    // Редактирование, но текст не показать (не расшифровано) — поле
    // `disabled`, сравнивать нечего.
    if (_initialText == null) return;

    if (text == _initialText) return;

    if (text.trim().isEmpty) {
      widget.onChanged?.call(const EncryptedValueCleared());
      return;
    }

    final keys = _keyNames;
    widget.onChanged?.call(
      EncryptedValueChanged(
        LocalizedValue(value: _encrypt(text, keys), keys: keys),
      ),
    );
  }

  /// Шифрует паролями вибранних ключей — по очереди, в порядке выбора.
  String _encrypt(String value, List<String> keys) {
    var result = value;
    for (final name in keys) {
      final password = _keyVault.passwordFor(name);
      if (password == null || password.isEmpty) continue;
      result = CryptoJsAes.encrypt(result, password);
    }
    return result;
  }

  /// Назви обраних ключів у порядку вибору — саме їх чекає сервер.
  List<String> get _keyNames {
    final state = _keysCubit.state;
    final byId = state is EncryptionKeysReady
        ? {for (final key in state.keys) key.id: key.name}
        : const <int, String>{};
    return [
      for (final id in _selectedKeys)
        if (byId[id] case final name?) name,
    ];
  }

  /// Выбор/снятие ключа; нерасшифрованный сперва проводим через окно.
  Future<void> _toggleKey(EncryptionKey key) async {
    if (_selectedKeys.contains(key.id)) {
      setState(() => _selectedKeys.remove(key.id));
      _emit();
      return;
    }
    if (!_hasPassword(key.name)) {
      final ok = await _decrypt(key);
      if (!ok || !mounted) return;
    }
    setState(() => _selectedKeys.add(key.id));
    _emit();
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
    // Пароль зʼявився — назва могла стати доступною для редагування.
    if (mounted) {
      setState(() {
        if (_initialText == null && _canEdit) {
          _initialText = widget.initialValue?.deciphered(_keyVault.passwordFor);
          _text.text = _initialText ?? '';
        }
      });
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // Заглушка «not decrypted» не кладётся в поле: контроллер остаётся
    // пустым, а недоступность показывается disable-состоянием.
    final canEdit = _canEdit && widget.enabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _text,
          enabled: canEdit,
          autofocus: widget.autofocus,
          textCapitalization: widget.textCapitalization,
          textInputAction: widget.textInputAction,
          onChanged: (_) => _emit(),
          decoration: InputDecoration(
            labelText: widget.label,
            hintText: _isEdit && !_canEdit ? 'Зашифровано' : null,
          ),
        ),
        const SizedBox(height: 16),
        KeysMultiSelect(
          cubit: _keysCubit,
          selected: _selectedKeys,
          onToggle: _toggleKey,
        ),
      ],
    );
  }
}
