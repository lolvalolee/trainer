import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/note_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/content_type.dart';
import '../../../../domain/models/note.dart';
import '../../../../domain/models/related_object.dart';
import '../../../../domain/models/tag.dart';

part 'notes_state.dart';

/// Стан списку записок.
///
/// Тягне список із репозиторію, а також уміє створювати записки. Теги (для
/// мультиселекта у формі) вантажить окремо — вони не залежать від списку й
/// потрібні лише на екрані створення.
class NotesCubit extends Cubit<NotesState> {
  NotesCubit({required NoteRepository repository})
      : _repository = repository,
        super(const NotesLoading());

  final NoteRepository _repository;

  Future<void> load() async {
    emit(const NotesLoading());
    try {
      final notes = await _repository.fetchNotes();
      if (isClosed) return;
      emit(NotesReady(notes));
    } on AuthApiException catch (e) {
      if (!isClosed) emit(NotesFailed(e.message));
    } on StateError catch (e) {
      if (!isClosed) emit(NotesFailed(e.message));
    }
  }

  /// Завантажує всі теги. Помилку ковтаємо — форма лишиться без підказок,
  /// але користувач усе одно може вписати тег вручну.
  Future<List<Tag>> loadTags() async {
    try {
      return await _repository.fetchTags();
    } on AuthApiException {
      return const [];
    } on StateError {
      return const [];
    }
  }

  /// Створює записку і перечитує список. Повертає `true` при успіху.
  ///
  /// Якщо передано [related] — коментар привʼязуємо до обʼєкта: спершу знаходимо
  /// `content_type_id` за назвою типу (зі списку `/api/content-type/`), потім
  /// шлемо його разом з `object_id`. Якщо тип не знайдено — привʼязки не буде,
  /// але коментар усе одно створиться.
  Future<bool> add({
    required String value,
    required List<String> keys,
    required List<String> tags,
    RelatedObject? related,
  }) async {
    try {
      int? contentTypeId;
      if (related != null) {
        final types = await _repository.fetchContentTypes();
        for (final ContentType type in types) {
          if (type.name == related.contentTypeName) {
            contentTypeId = type.id;
            break;
          }
        }
      }
      await _repository.createNote(
        value: value,
        keys: keys,
        tags: tags,
        objectId: related?.objectId,
        contentTypeId: contentTypeId,
      );
    } on AuthApiException catch (e) {
      if (!isClosed) emit(NotesFailed(e.message));
      return false;
    } on StateError catch (e) {
      if (!isClosed) emit(NotesFailed(e.message));
      return false;
    }
    await load();
    return true;
  }
}
