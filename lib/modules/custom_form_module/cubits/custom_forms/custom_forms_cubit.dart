import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/custom_form_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/custom_form.dart';

part 'custom_forms_state.dart';

/// The state of the custom form list.
///
/// It only pulls the list from the repository and performs changes (creating,
/// deleting), after which it re-reads the list.
class CustomFormsCubit extends Cubit<CustomFormsState> {
  CustomFormsCubit({
    required CustomFormRepository repository,
  })  : _repository = repository,
        super(const CustomFormsLoading());

  final CustomFormRepository _repository;

  Future<void> load() async {
    emit(const CustomFormsLoading());
    try {
      final forms = await _repository.fetchForms();
      if (isClosed) return;
      emit(CustomFormsReady(forms));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(CustomFormsFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(CustomFormsFailed(e.message));
    }
  }

  /// Creates a form and re-reads the list. Returns `true` on success.
  Future<bool> add({
    required String value,
    required List<String> keys,
    required List<CustomFormItem> items,
  }) {
    return _mutate(
      () => _repository.createForm(value: value, keys: keys, items: items),
    );
  }

  /// Deletes a form and re-reads the list.
  Future<bool> remove(int id) {
    return _mutate(() => _repository.deleteForm(id: id));
  }

  /// The shared wrapper of the mutating operations.
  ///
  /// It catches any error — a network one ([AuthApiException]) or a missing
  /// token ([StateError]) — so `false` always comes back.
  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
    } on AuthApiException catch (e) {
      if (!isClosed) emit(CustomFormsFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(CustomFormsFailed(e.message));
      return false;
    }
    await load();
    return true;
  }
}
