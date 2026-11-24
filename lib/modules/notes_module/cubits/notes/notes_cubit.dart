import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../data/repositories/note_repository.dart';
import '../../../../data/services/auth_api.dart';
import '../../../../domain/models/note.dart';
import '../../../../domain/models/related_object.dart';
import '../../../../domain/models/tag.dart';

part 'notes_state.dart';

/// The state of the note list.
///
/// It pulls the list from the repository and can create notes. Tags (for the
/// multi-select in the form) are loaded separately — they do not depend on the
/// list and are only needed on the creation screen.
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

  /// Loads all tags. The error is swallowed — the form stays without
  /// suggestions, but the user can still type a tag by hand.
  Future<List<Tag>> loadTags() async {
    try {
      return await _repository.fetchTags();
    } on AuthApiException {
      return const [];
    } on StateError {
      return const [];
    }
  }

  /// Creates a note and re-reads the list. Returns `true` on success.
  ///
  /// When [related] is passed the comment is linked to the object: the
  /// `content_type_id` is taken by the type name from the shared directory (it
  /// is loaded at start-up) and then sent together with `object_id`. When the
  /// type is not found there is no link, but the comment is still created.
  Future<bool> add({
    required String value,
    required List<String> keys,
    required List<String> tags,
    RelatedObject? related,
  }) async {
    try {
      final contentTypeId = related == null
          ? null
          : _repository.contentTypesIdByName(
              related.contentTypeName,
            );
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
