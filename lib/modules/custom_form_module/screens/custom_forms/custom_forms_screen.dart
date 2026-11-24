import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/custom_form.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/deciphered_text.dart';
import '../../custom_form_routes_config.dart';
import '../../cubits/custom_forms/custom_forms_cubit.dart';

/// The custom form list: viewing and deleting.
///
/// Editing is not provided yet — creating (FAB) and deleting only.
class CustomFormsScreen extends StatefulWidget {
  const CustomFormsScreen({super.key});

  @override
  State<CustomFormsScreen> createState() => _CustomFormsScreenState();
}

class _CustomFormsScreenState extends State<CustomFormsScreen> {
  final CustomFormsCubit _cubit = Modular.get<CustomFormsCubit>();

  @override
  void initState() {
    super.initState();
    // Load by ourselves when there is no data yet. Relying on the dashboard
    // is unwise: if the screen is opened while the list is still `Loading`, an
    // endless spinner would show. When the state is already `Ready` no
    // unnecessary request is made.
    if (_cubit.state is! CustomFormsReady) _cubit.load();
  }

  // Re-read the list after coming back from the creation form.

  Future<void> _openCreateForm() async {
    await Modular.to.pushNamed(CustomFormCreateRoute().path());
    if (mounted) _cubit.load();
  }

  Future<void> _confirmDelete(CustomForm form) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('customForms.deleteTitle'.tr()),
        content: Text(
          'customForms.deleteQuestion'.tr(args: [form.name.text]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text('common.delete'.tr()),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final ok = await _cubit.remove(form.id);
    if (!ok) _showError();
  }

  void _showError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('common.unknownError'.tr())),
    );
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'customForms.title'.tr(),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openCreateForm,
          icon: const Icon(Icons.add),
          label: Text('common.add'.tr()),
        ),
        child: BlocBuilder<CustomFormsCubit, CustomFormsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            CustomFormsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            CustomFormsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            CustomFormsReady(:final forms) => forms.isEmpty
                ? AppMessage(
                    icon: Icons.description_outlined,
                    title: 'customForms.empty'.tr(),
                  )
                : _FormsList(
                    forms: forms,
                    onDelete: _confirmDelete,
                  ),
          },
        ),
      );
}

/// The form list: a row with the name and the delete button.
class _FormsList extends StatelessWidget {
  const _FormsList({
    required this.forms,
    required this.onDelete,
  });

  final List<CustomForm> forms;

  /// The key password by its name — to decipher the form name.
  final ValueChanged<CustomForm> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 16),
      itemCount: forms.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final form = forms[index];
        return Container(
          key: ValueKey(form.id),
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DecipheredText(
                      value: form.name,
                      style: theme.textTheme.bodyMedium,
                      emptyText: 'common.noName'.tr(),
                    ),
                    if (form.items.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          form.items
                              .map(
                                (item) => item.fieldLabel.isEmpty
                                    ? item.name
                                    : item.fieldLabel,
                              )
                              .join(', '),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: 'common.delete'.tr(),
                color: theme.colorScheme.error,
                onPressed: () => onDelete(form),
              ),
            ],
          ),
        );
      },
    );
  }
}
