import 'package:equatable/equatable.dart';

import '../../utils/json.dart';
import 'localized_value.dart';

/// Тип награди з `GET /api/point-type/`.
///
/// [name] — шифроване поле (`{value, keys}`), як назви інших обʼєктів.
/// [totalAmount] — **обчислюване на сервері** поле: скільки балів лишилось.
/// У формі його немає й назад не надсилаємо — сервер сам веде облік.
/// [extraData] — довільний плоский словник, зберігаємо як сирий `Map`.
class PointType extends Equatable {
  const PointType({
    required this.id,
    this.name = const LocalizedValue(),
    this.totalAmount,
    this.extraData,
  });

  factory PointType.fromJson(Map<String, dynamic> json) => PointType(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: LocalizedValue.fromJson(json['name']),
        // Через [asMap]: на web мапа приходить як ImmutableMap.
        extraData: asMap(json['extra_data']),
        totalAmount: (json['total_amount'] as num?)?.toInt(),
      );

  /// Технічна назва типу для довідника `content_type` (`PointType`).
  static const String verboseName = 'PointType';

  final int id;
  final LocalizedValue name;

  /// Обчислюване сервером, лише для читання. `null` — сервер ще не порахував.
  final int? totalAmount;

  final Map<String, dynamic>? extraData;

  @override
  List<Object?> get props => [id, name, totalAmount, extraData];
}
