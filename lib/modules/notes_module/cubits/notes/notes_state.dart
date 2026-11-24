part of 'notes_cubit.dart';

/// `sealed` — the compiler makes sure a `switch` handles every state..
sealed class NotesState extends Equatable {
  const NotesState();

  @override
  List<Object?> get props => const [];
}

class NotesLoading extends NotesState {
  const NotesLoading();
}

class NotesReady extends NotesState {
  const NotesReady(this.notes);

  final List<Note> notes;

  @override
  List<Object?> get props => [notes];
}

class NotesFailed extends NotesState {
  const NotesFailed(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
