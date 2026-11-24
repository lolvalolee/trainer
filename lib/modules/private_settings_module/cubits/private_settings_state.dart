part of 'private_settings_cubit.dart';

/// `sealed` — the compiler makes sure a `switch` handles every state.
sealed class PrivateSettingsState extends Equatable {
  const PrivateSettingsState();

  @override
  List<Object?> get props => const [];
}

class PrivateSettingsLoading extends PrivateSettingsState {
  const PrivateSettingsLoading();
}

class PrivateSettingsReady extends PrivateSettingsState {
  const PrivateSettingsReady(this.settings);

  final PrivateSettings settings;

  @override
  List<Object?> get props => [settings];
}

class PrivateSettingsFailed extends PrivateSettingsState {
  const PrivateSettingsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
