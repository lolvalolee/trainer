import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/note.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/notes/notes_cubit.dart';
import '../../notes_routes_config.dart';

/// Список записок: текст і теги.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final NotesCubit _cubit = Modular.get<NotesCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    // Якщо дані вже завантажені — не дублюємо запит.
    if (_cubit.state is! NotesReady) _cubit.load();
  }

  Future<void> _openCreate() async {
    await Modular.to.pushNamed(NoteCreateRoute().path());
    if (mounted) _cubit.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'notes.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreate,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<NotesCubit, NotesState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            NotesLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            NotesFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            NotesReady(:final notes) => notes.isEmpty
                ? AppMessage(
                    icon: Icons.sticky_note_2_outlined,
                    title: 'notes.empty'.tr(),
                  )
                : _NotesList(
                    notes: notes,
                    passwordFor: _keyVault.passwordFor,
                  ),
          },
        ),
      );
}

/// Список записок: текст зверху, рядок тегів знизу.
class _NotesList extends StatelessWidget {
  const _NotesList({required this.notes, required this.passwordFor});

  final List<Note> notes;

  /// Пароль ключа за його назвою — щоб розшифрувати текст записки.
  final String? Function(String name) passwordFor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: notes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final note = notes[index];
        final text = note.text.deciphered(passwordFor);
        return Container(
          key: ValueKey(note.id),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                style: theme.textTheme.bodyMedium,
              ),
              if (note.tags.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    note.tags.join(' '),
                    style: theme.textTheme.labelSmall,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
