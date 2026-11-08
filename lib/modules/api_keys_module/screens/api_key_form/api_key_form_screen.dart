import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/api_keys_cubit.dart';

/// Екран створення API-ключа.
///
/// Сервер очікує `{ name, key }` — обидва поля обов'язкові. Редагування
/// створеного ключа не передбачено: лише створення й видалення зі списку.
class ApiKeyFormScreen extends StatefulWidget {
  const ApiKeyFormScreen({super.key});

  @override
  State<ApiKeyFormScreen> createState() => _ApiKeyFormScreenState();
}

class _ApiKeyFormScreenState extends State<ApiKeyFormScreen> {
  final ApiKeysCubit _cubit = Modular.get<ApiKeysCubit>();

  final _name = TextEditingController();
  final _key = TextEditingController();

  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final name = _name.text.trim();
    final key = _key.text.trim();
    if (name.isEmpty || key.isEmpty) return;

    setState(() => _busy = true);
    final ok = await _cubit.add(name: name, key: key);
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      Modular.to.pop();
    } else {
      // Текст помилки — той, що повернув сервер (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'Помилка створення');
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Новий API ключ',
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 24),
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Назва'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _key,
              maxLines: 5,
              minLines: 3,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'Ключ',
                alignLabelWithHint: true,
              ),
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
