import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:flutter_starter/data/repositories/key_vault_repository.dart';
import 'package:flutter_starter/domain/models/localized_value.dart';
import 'package:flutter_starter/utils/cryptojs_aes.dart';
import 'package:flutter_starter/widgets/app_core/deciphered_text.dart';
import 'package:flutter_test/flutter_test.dart';

/// Перевіряє, що [DecipheredText] сам перебудовується, коли вводять пароль.
///
/// Причина, чому це варто тримати в тесті: `EncryptionKeysCubit` на введення
/// пароля нічого не емітить (він знає лише список ключів), тож подія йде від
/// `KeyVaultRepository`. Якщо хтось прибере звідти `notifyListeners()` або
/// підписку у віджеті — заглушка «not decrypted» так і лишиться на екрані, і
/// жодна інша перевірка цього не помітить.
void main() {
  setUpAll(() {
    Modular.init(_TestModule());
  });

  tearDownAll(Modular.dispose);

  // Кожен тест — з чистим сховищем: пароль з попереднього не має впливати.
  setUp(() => Modular.get<KeyVaultRepository>().clear());

  testWidgets('текст розшифровується після збереження пароля', (tester) async {
    final vault = Modular.get<KeyVaultRepository>();
    final value = LocalizedValue(
      value: CryptoJsAes.encrypt('Секрет', 'пароль'),
      keys: const ['k'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DecipheredText(value: value)),
      ),
    );

    // Пароля ще немає — заглушка, а не текст.
    expect(find.text('not decrypted'), findsOneWidget);
    expect(find.text('Секрет'), findsNothing);

    // Ввели пароль: подія йде від сховища, екран не перемальовується цілком.
    await vault.save('k', 'пароль');
    await tester.pump();

    expect(find.text('Секрет'), findsOneWidget);
    expect(find.text('not decrypted'), findsNothing);
  });

  testWidgets('emptyText показується замість порожнього результату',
      (tester) async {
    final vault = Modular.get<KeyVaultRepository>();
    final value = LocalizedValue(
      value: CryptoJsAes.encrypt('   ', 'пароль'),
      keys: const ['k'],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DecipheredText(value: value, emptyText: 'без назви'),
        ),
      ),
    );

    await vault.save('k', 'пароль');
    await tester.pump();

    expect(find.text('без назви'), findsOneWidget);
  });
}

/// Модуль-заглушка: тільки сховище паролів, більше віджіту нічого не треба.
class _TestModule extends Module {
  @override
  void binds(i) => i.addSingleton(KeyVaultRepository.new);
}
