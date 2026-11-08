import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../cubits/user_status_cubit.dart';

/// Екран створення статусу (`POST /api/user-status/`).
///
/// Назва — шифроване поле: [EncryptedTextField] сам тримає вибір ключів,
/// шифрує текст їхніми паролями й віддає готовий `{value, keys}`.
/// Інших полів немає: `on` задає сервер своїм значенням за замовчуванням,
/// перемикається вона шестерінкою у списку.
class UserStatusFormScreen extends StatefulWidget {
  const UserStatusFormScreen({super.key});

  @override
  State<UserStatusFormScreen> createState() => _UserStatusFormScreenState();
}

class _UserStatusFormScreenState extends State<UserStatusFormScreen> {
  final UserStatusCubit _cubit = Modular.get<UserStatusCubit>();

  /// Готове до відправки значення (або `null`, якщо поле не заповнили).
  LocalizedValue? _name;

  bool _busy = false;

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name;
    if (name == null || name.value.trim().isEmpty) return;

    setState(() => _busy = true);
    final ok = await _cubit.create(name);
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      Modular.to.pop();
    } else {
      // Текст помилки — той, що повернув сервер (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'Помилка створення');
    }
  }

  /// Поле змінилось: шифроване значення, «очищено» або «не трогали».
  void _onNameChanged(EncryptedFieldValue value) {
    setState(() {
      _name = switch (value) {
        EncryptedValueChanged(:final value) => value,
        _ => null,
      };
    });
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Новий статус',
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            EncryptedTextField(
              label: 'Назва',
              autofocus: true,
              onChanged: _onNameChanged,
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Додати'),
              ),
            ),
          ],
        ),
      );
}
