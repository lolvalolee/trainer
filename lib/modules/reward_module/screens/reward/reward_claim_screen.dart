import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/reward_point_price.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../point_type_module/cubits/point_type_cubit.dart';
import '../../cubits/reward_point_price_cubit.dart';

/// Погашення награди: форма з **одним** полем — сумою.
///
/// Поле передзаповнене ціною (`price.price`); сервер приймає
/// `POST /api/point-record/` з `point_type` і `record`.
class RewardClaimScreen extends StatefulWidget {
  const RewardClaimScreen({
    super.key,
    required this.pricesCubit,
    required this.price,
  });

  final RewardPointPriceCubit pricesCubit;

  /// Ціна, за якою погашаємо: звідси тип нагороди й сума за замовчуванням.
  final RewardPointPrice price;

  @override
  State<RewardClaimScreen> createState() => _RewardClaimScreenState();
}

class _RewardClaimScreenState extends State<RewardClaimScreen> {
  final TextEditingController _record = TextEditingController();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // Поле передзаповнене ціною — користувач може її змінити.
    _record.text = widget.price.price?.toString() ?? '';
  }

  @override
  void dispose() {
    _record.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    if (_saving) return;

    final pointTypeId = widget.price.pointTypeId;
    if (pointTypeId == null) {
      AppNotice.error('У ціни не вказано тип нагороди');
      return;
    }

    // Кому приймаємо як десяткову точку (укр. розкладка).
    final record = double.tryParse(_record.text.trim().replaceAll(',', '.'));
    if (record == null) {
      AppNotice.error('Вкажіть суму числом');
      return;
    }

    setState(() => _saving = true);
    final ok = await widget.pricesCubit.claim(
      pointTypeId: pointTypeId,
      record: record,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Modular.to.pop();
      AppNotice.success('Бали списано');
    } else {
      AppNotice.error(widget.pricesCubit.takeError() ?? 'Помилка списання');
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Погасити нагороду',
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _record,
                      enabled: !_saving,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Ціна',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _typeLabel(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving ? null : _claim,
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

  /// Підпис типу нагороди під полем (назва — зі списку Point type).
  String _typeLabel() {
    final id = widget.price.pointTypeId;
    if (id == null) return 'Тип не вказано';

    final cubit = Modular.get<PointTypeCubit>();
    final state = cubit.state;
    if (state is! PointTypeReady) return 'Тип #$id';

    for (final type in state.pointTypes) {
      if (type.id != id) continue;
      final name = type.name.deciphered(_keyVault.passwordFor).trim();
      if (name.isEmpty || name == 'not decrypted') return 'Тип #$id';
      return name;
    }
    return 'Тип #$id';
  }
}
