part of 'custom_forms_cubit.dart';

/// `sealed` — the compiler makes sure a `switch` handles every state.
sealed class CustomFormsState extends Equatable {
  const CustomFormsState();

  @override
  List<Object?> get props => const [];
}

class CustomFormsLoading extends CustomFormsState {
  const CustomFormsLoading();
}

class CustomFormsReady extends CustomFormsState {
  const CustomFormsReady(this.forms);

  final List<CustomForm> forms;

  @override
  List<Object?> get props => [forms];
}

class CustomFormsFailed extends CustomFormsState {
  const CustomFormsFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
