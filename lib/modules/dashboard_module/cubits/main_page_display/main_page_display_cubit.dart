import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/main_page_display_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/main_page_display_item.dart';

part 'main_page_display_state.dart';

/// The state of the main page display list.
///
/// It only pulls the list from the repository and turns the result into state.
/// The dashboard shows the entries from it that it knows how to render.
class MainPageDisplayCubit extends Cubit<MainPageDisplayState> {
  MainPageDisplayCubit({required MainPageDisplayRepository repository})
      : _repository = repository,
        super(const MainPageDisplayLoading());

  final MainPageDisplayRepository _repository;

  Future<void> load() async {
    emit(const MainPageDisplayLoading());
    try {
      final items = await _repository.fetchItems();
      if (isClosed) return;
      emit(MainPageDisplayReady(items));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(MainPageDisplayFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(MainPageDisplayFailed(e.message));
    }
  }
}
