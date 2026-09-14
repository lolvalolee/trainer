import 'package:equatable/equatable.dart';

/// Ключ шифрування з `GET /api/encryption-key/`.
///
/// Сервер віддає пагінований список. Поля: `name` (обовʼязкове),
/// `check_phrase` (перевірочна фраза, необовʼязкова) і `user_group`
/// (привʼязка до групи, лише для читання — у списку не потрібна).
///
/// Редагування не передбачено: ключ або створюють, або видаляють.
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
