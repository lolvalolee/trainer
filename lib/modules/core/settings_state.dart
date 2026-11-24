part of 'settings_cubit.dart';

/// A wrapper state around a single model.
///
/// `Cubit<AppSettings>` could be returned directly, but a separate class leaves
/// room for fields that belong to the screen rather than to the storage — say,
/// "a save is in progress".
class SettingsState extends Equatable {
  const SettingsState(this.settings);

  final AppSettings settings;

  @override
  List<Object?> get props => [settings];
}
