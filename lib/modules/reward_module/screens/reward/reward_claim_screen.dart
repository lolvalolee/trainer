import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/reward_point_price.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../point_type_module/cubits/point_type_cubit.dart';
import '../../cubits/reward_point_price_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// Claiming a reward: a form with a **single** field — the amount.
///
/// The field is prefilled with the price (`price.price`); the server accepts
/// `POST /api/point-record/` with `point_type` and `record`.
class RewardClaimScreen extends StatefulWidget {
  const RewardClaimScreen({
    super.key,
    required this.pricesCubit,
    required this.price,
  });

  final RewardPointPriceCubit pricesCubit;

  /// The price being claimed: the point type and the default amount come from
  /// it.
  final RewardPointPrice price;

  @override
  State<RewardClaimScreen> createState() => _RewardClaimScreenState();
}

class _RewardClaimScreenState extends State<RewardClaimScreen> {
  final TextEditingController _record = TextEditingController();

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    // The field is prefilled with the price — the user may change it.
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
      AppNotice.error('rewards.noPointType'.tr());
      return;
    }

    // A comma is accepted as the decimal separator (a ukrainian keyboard).
    final record = double.tryParse(_record.text.trim().replaceAll(',', '.'));
    if (record == null) {
      AppNotice.error('rewards.amountNotNumber'.tr());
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
      AppNotice.success('rewards.pointsWrittenOff'.tr());
    } else {
      AppNotice.error(
        widget.pricesCubit.takeError() ?? 'rewards.claimError'.tr(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'rewards.claimTitle'.tr(),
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
                      decoration: InputDecoration(
                        labelText: 'rewards.amountLabel'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    _LabelText(
                      label: _typeLabel(),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SubmitButton(
              label: 'common.save'.tr(),
              saving: _saving,
              onPressed: _saving ? null : _claim,
            ),
            const SizedBox(height: 12),
          ],
        ),
      );

  /// The point type label under the field (the name comes from the point type
  /// list).
  ///
  /// A `LocalizedValue` (the type name, which renders itself) or a ready
  /// string.
  Object _typeLabel() {
    final id = widget.price.pointTypeId;
    if (id == null) return 'rewards.noPointTypeShort'.tr();

    final cubit = Modular.get<PointTypeCubit>();
    final state = cubit.state;
    if (state is! PointTypeReady) return 'rewards.pointTypeById'.tr(args: ['$id']);

    for (final type in state.pointTypes) {
      if (type.id == id) return type.name;
    }
    return 'rewards.pointTypeById'.tr(args: ['$id']);
  }
}

/// A label that may be either an encrypted value or a ready string.
class _LabelText extends StatelessWidget {
  const _LabelText({required this.label, this.style});

  final Object label;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => switch (label) {
        final LocalizedValue value => DecipheredText(value: value, style: style),
        final String text => Text(text, style: style),
        _ => const SizedBox.shrink(),
      };
}
