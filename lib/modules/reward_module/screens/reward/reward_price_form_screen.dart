import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/localized_value.dart';
import '../../../../domain/models/point_type.dart';
import '../../../../domain/models/reward_point_price.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../../point_type_module/cubits/point_type_cubit.dart';
import '../../cubits/reward_point_price_cubit.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// What the price form receives through `arguments`.
///
/// The price cubit lives on the reward details screen (it knows the rewardId),
/// so the form takes it from there — and a change lands in that very list.
class RewardPriceFormArgs {
  const RewardPriceFormArgs({required this.pricesCubit, this.price});

  final RewardPointPriceCubit pricesCubit;

  /// The original being edited; `null` means create.
  final RewardPointPrice? price;
}

/// The reward price form — shared by creating and editing.
///
/// Two fields:
/// - **point type** — a dropdown built from the point type list (the name is
///   decrypted; without the key password the id is shown);
/// - **price** — a number in the type's points.
///
/// An empty [priceId] means create.
class RewardPriceFormScreen extends StatefulWidget {
  const RewardPriceFormScreen({
    super.key,
    required this.pricesCubit,
    this.priceId,
    this.price,
  });

  final RewardPointPriceCubit pricesCubit;
  final int? priceId;

  /// The original being edited (from `arguments`).
  final RewardPointPrice? price;

  @override
  State<RewardPriceFormScreen> createState() => _RewardPriceFormScreenState();
}

class _RewardPriceFormScreenState extends State<RewardPriceFormScreen> {
  final PointTypeCubit _pointTypes = Modular.get<PointTypeCubit>();
  final TextEditingController _price = TextEditingController();

  int? _pointTypeId;
  bool _saving = false;

  bool get _isEdit => widget.priceId != null;

  @override
  void initState() {
    super.initState();
    // The type list may not be loaded yet — then the pick is unavailable.
    if (_pointTypes.state is! PointTypeReady) _pointTypes.load();

    final price = widget.price;
    if (price != null) {
      _pointTypeId = price.pointTypeId;
      _price.text = price.price?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  /// Saves the price. `false` means the server refused or a field was empty.
  Future<void> _save() async {
    if (_saving) return;
    final pointTypeId = _pointTypeId;
    // The price is fractional; a comma is accepted as the decimal separator (a
    // ukrainian keyboard).
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (pointTypeId == null) {
      AppNotice.error('rewards.pickPointType'.tr());
      return;
    }
    if (price == null) {
      AppNotice.error('rewards.priceNotNumber'.tr());
      return;
    }

    setState(() => _saving = true);
    final ok = await widget.pricesCubit.save(
      pk: widget.priceId,
      pointTypeId: pointTypeId,
      price: price,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Modular.to.pop();
    } else {
      AppNotice.error(
        widget.pricesCubit.takeError() ?? 'common.saveError'.tr(),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: _isEdit
            ? 'rewards.editPriceTitle'.tr()
            : 'rewards.newPriceTitle'.tr(),
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _pointTypeField(),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _price,
                      enabled: !_saving,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'rewards.priceLabel'.tr(),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SubmitButton(
              label: 'common.save'.tr(),
              saving: _saving,
              onPressed: _saving ? null : _save,
            ),
            const SizedBox(height: 12),
          ],
        ),
      );

  /// The point type dropdown.
  Widget _pointTypeField() => BlocBuilder<PointTypeCubit, PointTypeState>(
        bloc: _pointTypes,
        builder: (context, state) {
          final types = switch (state) {
            PointTypeReady(:final pointTypes) => pointTypes,
            _ => const <PointType>[],
          };

          // The pick may have come from the server before the list did — then
          // `_pointTypeId` is kept even when it is not in the list.
          final known = types.any((t) => t.id == _pointTypeId);
          final value = known ? _pointTypeId : null;

          return DropdownButtonFormField<int>(
            initialValue: value,
            decoration: InputDecoration(
              labelText: 'rewards.pointTypeLabel'.tr(),
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final type in types)
                DropdownMenuItem(
                  value: type.id,
                  child: _LabelText(label: _typeLabel(type)),
                ),
            ],
            onChanged: _saving
                ? null
                : (id) => setState(() => _pointTypeId = id),
          );
        },
      );

  /// The type label in the list: the name (a `LocalizedValue`, which renders
  /// itself) or a ready string.
  Object _typeLabel(PointType type) => type.name;
}

/// A label in the list: either an encrypted value or a ready string.
class _LabelText extends StatelessWidget {
  const _LabelText({required this.label});

  final Object label;

  @override
  Widget build(BuildContext context) => switch (label) {
        final LocalizedValue value => DecipheredText(
            value: value,
            emptyText: 'rewards.pointTypeById'.tr(args: ['?']),
          ),
        final String text => Text(text),
        _ => const SizedBox.shrink(),
      };
}
