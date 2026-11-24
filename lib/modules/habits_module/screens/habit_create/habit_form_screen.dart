import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../cubits/habits/habits_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The habit form: the name (encrypted) and the count per day.
///
/// All the encryption logic lives in [EncryptedTextField] (picking keys,
/// disabled without a password, the encrypted value). The form only collects the
/// result and hands it to the cubit.
class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key});

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final HabitsCubit _cubit = Modular.get<HabitsCubit>();

  final TextEditingController _count = TextEditingController();

  /// What the field sends as `name`: not touched, cleared or changed.
  EncryptedFieldValue _name = const EncryptedValueUnchanged();

  bool _saving = false;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    // Creating only, here: "not touched" means empty — nothing to send.
    final name = _name;
    if (name is! EncryptedValueChanged || _saving) return;

    // An empty field leaves `countPerDay` as `null` (the value is not set).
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
                    // The encrypted field and the key choice — one block.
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
            // The shared save button, at the bottom.
            SubmitButton(
              label: 'common.save'.tr(),
              saving: _saving,
              onPressed: _saving ? null : _save,
            ),
            const SizedBox(height: 12),
          ],
        ),
      );
}
