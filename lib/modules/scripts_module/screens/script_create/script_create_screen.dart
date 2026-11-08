import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/scripts/scripts_cubit.dart';

/// Форма створення скрипта-обробника.
///
/// Поля відповідають контракту `POST /api/handler/`:
/// - `path` — шлях скрипта (обовʼязковий);
/// - `name` — назва (обовʼязкова);
/// - `description` — опис (необовʼязковий);
/// - `max_outgoing_requests` — ліміт запитів (`null`, якщо не задано);
/// - `disabled` — чи вимкнений скрипт.
class ScriptCreateScreen extends StatefulWidget {
  const ScriptCreateScreen({super.key});

  @override
  State<ScriptCreateScreen> createState() => _ScriptCreateScreenState();
}

class _ScriptCreateScreenState extends State<ScriptCreateScreen> {
  final ScriptsCubit _cubit = Modular.get<ScriptsCubit>();

  final TextEditingController _path = TextEditingController();
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();
  final TextEditingController _maxOutgoingRequests = TextEditingController();

  /// Чи вимкнений скрипт. За замовчуванням — увімкнений.
  bool _disabled = false;

  bool _saving = false;

  @override
  void dispose() {
    _path.dispose();
    _name.dispose();
    _description.dispose();
    _maxOutgoingRequests.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;

    final path = _path.text.trim();
    final name = _name.text.trim();
    if (path.isEmpty || name.isEmpty) {
      AppNotice.error('Заповніть шлях і назву');
      return;
    }

    // Порожній ліміт — надсилаємо `null` (сервер бере своє значення).
    final maxRaw = _maxOutgoingRequests.text.trim();
    final maxOutgoingRequests = maxRaw.isEmpty ? null : int.tryParse(maxRaw);
    if (maxRaw.isNotEmpty && maxOutgoingRequests == null) {
      AppNotice.error('Ліміт запитів має бути числом');
      return;
    }

    setState(() => _saving = true);
    final ok = await _cubit.create(
      path: path,
      name: name,
      description: _description.text.trim(),
      maxOutgoingRequests: maxOutgoingRequests,
      disabled: _disabled,
    );
    if (!mounted) return;

    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('Обробник створено');
      Navigator.of(context).pop();
    } else {
      // Текст помилки — той, що повернув сервер (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'Помилка створення');
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Новий обробник',
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _path,
                      decoration: const InputDecoration(
                        labelText: 'Шлях',
                        hintText: 'dev/test.py',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Назва'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _description,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Опис'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _maxOutgoingRequests,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Макс. вихідних запитів',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Вимкнений'),
                      value: _disabled,
                      onChanged: (value) =>
                          setState(() => _disabled = value),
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
