import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/custom_form_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/custom_form.dart';

part 'custom_forms_state.dart';

/// Стан списку произвольных форм.
///
/// Лише тягне список із репозиторію та виконує зміни (створення, видалення),
/// після яких перечитує список.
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

  /// Створює форму і перечитує список. Повертає `true` при успіху.
  Future<bool> add({
    required String value,
    required List<String> keys,
    required List<CustomFormItem> items,
  }) {
    return _mutate(
      () => _repository.createForm(value: value, keys: keys, items: items),
    );
  }

  /// Видаляє форму і перечитує список.
  Future<bool> remove(int id) {
    return _mutate(() => _repository.deleteForm(id: id));
  }

  /// Спільна обгортка для змінних операцій.
  ///
  /// Ловить будь-яку помилку — мережеву ([AuthApiException]) чи відсутність
  /// токена ([StateError]) — щоб назовні завжди повертався `false`.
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
