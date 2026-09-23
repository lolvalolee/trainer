import 'package:equatable/equatable.dart';

/// Тип значення довільного поля з `extra_data`.
///
/// `extra_data` на сервері — звичайний словник `{ name: value }`. Тип окремим
/// полем не передається, його відновлюють за самим значенням. Тому тримаємо
/// його на клієнті лише щоб знати, як будувати поле вводу й у який JSON-тип
/// приводити значення.
enum ExtraFieldType {
  string('string'),
  integer('int'),
  datetime('datetime');

  const ExtraFieldType(this.wire);

  /// Рядок, який показуємо у випадаючому списку й (за потреби) шлемо назовні.
  final String wire;

  /// Тип за його рядковим поданням; невідоме трактуємо як [string].
  static ExtraFieldType fromWire(String value) => values.firstWhere(
        (type) => type.wire == value,
        orElse: () => ExtraFieldType.string,
      );
}

/// Одне довільне поле `extra_data`: назва, тип і введене значення.
///
/// Використовується всюди, де користувач сам формує `extra_data`, тож живе як
/// окрема переиспользуемая модель, а не всередині конкретного екрана.
class ExtraField extends Equatable {
  const ExtraField({
    this.name = '',
    this.label = '',
    this.type = ExtraFieldType.string,
    this.rawValue = '',
  });

  /// Назва поля — ключ у словнику `extra_data`.
  final String name;

  /// Підпис для користувача (напр. з `field_label` произвольной форми).
  ///
  /// У сам `extra_data` не йде — лише підказує, що за поле. Порожній, якщо
  /// поле додане вручну.
  final String label;

  final ExtraFieldType type;

  /// Сире значення, яке ввів користувач (завжди рядок).
  ///
  /// У JSON його перетворює [jsonValue] згідно з [type].
  final String rawValue;

  ExtraField copyWith({
    String? name,
    String? label,
    ExtraFieldType? type,
    String? rawValue,
  }) =>
      ExtraField(
        name: name ?? this.name,
        label: label ?? this.label,
        type: type ?? this.type,
        rawValue: rawValue ?? this.rawValue,
      );

  /// Чи заповнене поле — порожні рядки у словник не додаємо.
  bool get isFilled => name.trim().isNotEmpty && rawValue.trim().isNotEmpty;

  /// Значення у вигляді, придатному для JSON згідно з [type].
  ///
  /// `int` — числом, `datetime` — ISO-рядком **в UTC** (`...Z`), `string` —
  /// рядком. UTC поки жорстко; згодом братимемо таймзону з профілю.
  dynamic get jsonValue {
    switch (type) {
      case ExtraFieldType.string:
        return rawValue;
      case ExtraFieldType.integer:
        return int.tryParse(rawValue.trim()) ?? 0;
      case ExtraFieldType.datetime:
        final parsed = DateTime.tryParse(rawValue) ?? DateTime.now();
        return parsed.toUtc().toIso8601String();
    }
  }

  @override
  List<Object?> get props => [name, label, type, rawValue];
}
