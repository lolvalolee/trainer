import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/reward.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/encrypted_text_field.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';
import '../../cubits/reward_cubit.dart';

/// Форма нагороди — окремий екран, спільний для створення й редагування.
///
/// Єдине поле — назва (шифроване). [rewardId] порожній — створення, інакше —
/// редагування (нагороду беремо зі стану кубіта за id). Табів немає:
/// `extra_data` у нагороди не передбачено.
class RewardFormScreen extends StatefulWidget {
  const RewardFormScreen({super.key, this.rewardId});

  final int? rewardId;

  @override
  State<RewardFormScreen> createState() => _RewardFormScreenState();
}

class _RewardFormScreenState extends State<RewardFormScreen> {
  final RewardCubit _cubit = Modular.get<RewardCubit>();
  final EncryptionKeysCubit _keysCubit = Modular.get<EncryptionKeysCubit>();

  /// Готове до відправки значення (або `null`, якщо поле не заповнили).
  LocalizedValue? _name;

  /// Початкова назва (для редагування) — `EncryptedTextField` показує її сам.
  LocalizedValue? _initialName;

  bool _saving = false;

  bool get _isEdit => widget.rewardId != null;

  @override
  void initState() {
    super.initState();
    _initialName = _findReward()?.name;
    // `EncryptedTextField` сам вантажить список ключів, але після першого
    // введення — тож перше натискання клавіші припадало б на порожній список
    // і `onChanged` не викликався б. Тягнемо ключі заздалегідь.
    _keysCubit.load();
  }

  /// Дістає нагороду зі стану кубіта за id (список уже завантажено).
  Reward? _findReward() {
    final id = widget.rewardId;
    if (id == null) return null;
    return _cubit.findById(id);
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

  Future<void> _save() async {
    if (_saving) return;
    final name = _name;
    if (name == null || name.value.trim().isEmpty) return;

    setState(() => _saving = true);
    final ok = await _cubit.save(id: widget.rewardId, name: name);
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Modular.to.pop();
    } else {
      // Текст помилки — той, що повернув сервер (`detail`).
      AppNotice.error(_cubit.takeError() ?? 'Помилка збереження');
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: _isEdit ? 'Редагувати нагороду' : 'Нова нагорода',
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: EncryptedTextField(
                  label: 'Назва',
                  initialValue: _initialName,
                  autofocus: !_isEdit,
                  enabled: !_saving,
                  onChanged: _onNameChanged,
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
