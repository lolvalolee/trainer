import 'package:equatable/equatable.dart';

/// Налаштування, які переживають перезапуск застосунку.
///
/// Мови тут навмисно немає: її зберігає сам `easy_localization`
/// (`saveLocale: true`). Тримати копію ще й тут означало б два джерела правди,
/// які рано чи пізно розійдуться.
class AppSettings extends Equatable {
  const AppSettings({this.darkMode = false});

  const AppSettings.defaults() : this();

  final bool darkMode;

  AppSettings copyWith({bool? darkMode}) =>
      AppSettings(darkMode: darkMode ?? this.darkMode);

  @override
  List<Object?> get props => [darkMode];
}
