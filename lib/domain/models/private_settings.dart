import 'package:equatable/equatable.dart';

/// Приватні налаштування користувача з `GET /api/private-settings/`.
///
/// На користувача існує рівно один запис, і його можна лише редагувати
/// (без створення/видалення). `handler_repo` — звичайний рядок (не
/// шифрується): шлях на git-репозиторій у форматі `власник/назва`.
class PrivateSettings extends Equatable {
  const PrivateSettings({this.handlerRepo = ''});

  factory PrivateSettings.fromJson(Map<String, dynamic> json) =>
      PrivateSettings(
        handlerRepo: json['handler_repo'] as String? ?? '',
      );

  final String handlerRepo;

  @override
  List<Object?> get props => [handlerRepo];
}
