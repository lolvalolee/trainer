import 'package:equatable/equatable.dart';

/// An encryption key from `GET /api/encryption-key/`.
///
/// The server returns a paginated list. The fields: `name` (required),
/// `check_phrase` (a check phrase, optional) and `user_group` (a group link,
/// read-only — not needed in the list).
///
/// Editing is not supported: a key is either created or deleted.
class EncryptionKey extends Equatable {
  const EncryptionKey({
    required this.id,
    required this.name,
    this.checkPhrase,
  });

  factory EncryptionKey.fromJson(Map<String, dynamic> json) => EncryptionKey(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '',
        checkPhrase: json['check_phrase'] as String?,
      );

  final int id;
  final String name;
  final String? checkPhrase;

  @override
  List<Object?> get props => [id, name, checkPhrase];
}
