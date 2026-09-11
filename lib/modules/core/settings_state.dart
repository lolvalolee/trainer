part of 'settings_cubit.dart';

/// Стан-обгортка навколо однієї моделі.
///
/// Можна було б віддавати `Cubit<AppSettings>` напряму, але окремий клас
/// лишає місце для полів, які стосуються екрана, а не сховища — скажімо,
/// «зараз іде збереження».
class SettingsState extends Equatable {
  const SettingsState(this.settings);

  final AppSettings settings;

  @override
  List<Object?> get props => [settings];
}
