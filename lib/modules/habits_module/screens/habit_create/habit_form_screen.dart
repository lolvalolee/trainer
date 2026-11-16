import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../cubits/habits/habits_cubit.dart';

/// Форма створення привычки: назва (з шифруванням) і кількість на день.
///
/// Шифрування — вся логіка в [EncryptedTextField] (вибір ключів, disabled без
/// пароля, зашифроване значення). Форма лише збирає результат і шле в кубіт.
class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key});

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final HabitsCubit _cubit = Modular.get<HabitsCubit>();

  final TextEditingController _count = TextEditingController();

  /// Что поле отправит в `name`: не трогали / очистили / поменяли.
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  bool _saving = false;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Здесь только создание: «не трогали» = пусто, отправлять нечего.
    final name = _name;
    if (name is! EncryptedValueChanged || _saving) return;

    // Порожнє поле — `countPerDay` лишається `null` (не задаємо значення).
    final rawCount = _count.text.trim();
    final countPerDay = rawCount.isEmpty ? null : int.tryParse(rawCount);

    setState(() => _saving = true);
    final ok = await _cubit.add(
      value: name.value.value,
      keys: name.value.keys ?? const [],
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
                    // Шифроване поле + вибір ключів — разом, як один блок.
                    EncryptedTextField(
                      label: 'habits.name'.tr(),
                      autofocus: true,
                      enabled: !_saving,
                      textInputAction: TextInputAction.next,
                      onChanged: (v) => setState(() => _name = v),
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
