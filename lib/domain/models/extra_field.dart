import 'package:equatable/equatable.dart';

/// The value type of an `extra_data` field.
///
/// `extra_data` on the server is a plain dictionary `{ name: value }`. The type
/// is not sent as a separate field; it is recovered from the value itself. So
/// the client keeps it only to know how to build the input and which JSON type
/// to convert the value to.
enum ExtraFieldType {
  string('string'),
  integer('int'),
  datetime('datetime');

  const ExtraFieldType(this.wire);

  /// The string shown in the dropdown and (if needed) sent over the wire.
  final String wire;

  /// The type by its string form; an unknown one is treated as [string].
  static ExtraFieldType fromWire(String value) => values.firstWhere(
        (type) => type.wire == value,
        orElse: () => ExtraFieldType.string,
      );
}

/// One `extra_data` field: its name, type and entered value.
///
/// It is used wherever the user builds `extra_data` themselves, so it lives as a
/// separate reusable model rather than inside a particular screen.
class ExtraField extends Equatable {
  const ExtraField({
    this.name = '',
    this.label = '',
    this.type = ExtraFieldType.string,
    this.rawValue = '',
  });

  /// The field name — the key in the `extra_data` dictionary.
  final String name;

  /// The label shown to the user (from a custom form's `field_label`, for
  /// example).
  ///
  /// It does not go into `extra_data` — it only hints at what the field is.
  /// Empty when the field was added by hand.
  final String label;

  final ExtraFieldType type;

  /// The raw value the user entered (always a string).
  ///
  /// [jsonValue] converts it for JSON according to [type].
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

  /// Whether the field is filled — empty strings are not added to the map.
  bool get isFilled => name.trim().isNotEmpty && rawValue.trim().isNotEmpty;

  /// The value in a JSON-ready form according to [type].
  ///
  /// `int` becomes a number, `datetime` an ISO string **in UTC** (`...Z`),
  /// `string` a string. UTC is hard-coded for now; the profile timezone will
  /// come later.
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
