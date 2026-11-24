import 'package:equatable/equatable.dart';

/// The settings that survive an app restart.
///
/// The language is deliberately absent: `easy_localization` stores it itself
/// (`saveLocale: true`). Keeping a copy here as well would mean two sources of
/// truth, which sooner or later drift apart.
class AppSettings extends Equatable {
  const AppSettings({this.darkMode = false});

  const AppSettings.defaults() : this();

  final bool darkMode;

  AppSettings copyWith({bool? darkMode}) =>
      AppSettings(darkMode: darkMode ?? this.darkMode);

  @override
  List<Object?> get props => [darkMode];
}
