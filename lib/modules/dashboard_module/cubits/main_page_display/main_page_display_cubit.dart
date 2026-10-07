import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/main_page_display_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/main_page_display_item.dart';

part 'main_page_display_state.dart';

/// Стан списку «показ на головній».
///
/// Лише тягне список із репозиторію й перекладає результат у стан. Екран
/// головної показує з нього ті записи, які вміє відобразити.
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
