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

/// Що форма ціни отримує через `arguments`.
///
/// Кубіт цін живе на екрані перегляду нагороди (він знає `rewardId`), тож
/// форма бере його звідти — і зміна одразу потрапляє в той самий список.
class RewardPriceFormArgs {
  const RewardPriceFormArgs({required this.pricesCubit, this.price});

  final RewardPointPriceCubit pricesCubit;

  /// Оригінал для редагування; `null` — створення.
  final RewardPointPrice? price;
}

/// Форма ціни нагороди — спільна для створення й редагування.
///
/// Два поля:
/// - **тип нагороди** — випадаючий список зі списку Point type (назва
///   розшифрована; якщо пароля ключа немає — показуємо id);
/// - **ціна** — число в балах типу.
///
/// [priceId] порожній — створення.
class RewardPriceFormScreen extends StatefulWidget {
  const RewardPriceFormScreen({
    super.key,
    required this.pricesCubit,
    this.priceId,
    this.price,
  });

  final RewardPointPriceCubit pricesCubit;
  final int? priceId;

  /// Оригінал для редагування (з `arguments`).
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
    // Список типів міг ще не завантажитись — тоді недоступний вибір.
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

  /// Зберігає ціну. `false` — сервер відмовив або не заповнено.
  Future<void> _save() async {
    if (_saving) return;
    final pointTypeId = _pointTypeId;
    // Ціна дробова; кому приймаємо як десяткову точку (укр. розкладка).
    final price = double.tryParse(_price.text.trim().replaceAll(',', '.'));
    if (pointTypeId == null) {
      AppNotice.error('Оберіть тип нагороди');
      return;
    }
    if (price == null) {
      AppNotice.error('Вкажіть ціну числом');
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
      AppNotice.error(widget.pricesCubit.takeError() ?? 'Помилка збереження');
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: _isEdit ? 'Редагувати ціну' : 'Нова ціна',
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
                      decoration: const InputDecoration(
                        labelText: 'Ціна (бали)',
                        border: OutlineInputBorder(),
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

  /// Випадаючий список типів нагороди (Point type).
  Widget _pointTypeField() => BlocBuilder<PointTypeCubit, PointTypeState>(
        bloc: _pointTypes,
        builder: (context, state) {
          final types = switch (state) {
            PointTypeReady(:final pointTypes) => pointTypes,
            _ => const <PointType>[],
          };

          // Вибір міг прийти з сервера раніше за список — тоді лишаємо
          // поточне значення `_pointTypeId`, навіть якщо його нема в списку.
          final known = types.any((t) => t.id == _pointTypeId);
          final value = known ? _pointTypeId : null;

          return DropdownButtonFormField<int>(
            initialValue: value,
            decoration: const InputDecoration(
              labelText: 'Тип нагороди',
              border: OutlineInputBorder(),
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

  /// Підпис типу в списку: назва (`LocalizedValue`, покаже себе сама) або
  /// готовий рядок `Тип #<id>`.
  Object _typeLabel(PointType type) => type.name;
}

/// Підпис у списку: або шифроване значення, або готовий рядок.
class _LabelText extends StatelessWidget {
  const _LabelText({required this.label});

  final Object label;

  @override
  Widget build(BuildContext context) => switch (label) {
        final LocalizedValue value => DecipheredText(
            value: value,
            emptyText: 'Тип #?',
          ),
        final String text => Text(text),
        _ => const SizedBox.shrink(),
      };
}
