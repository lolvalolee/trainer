import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../data/repositories/key_vault_repository.dart';
import '../../../../domain/models/custom_form.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../custom_form_routes_config.dart';
import '../../cubits/custom_forms/custom_forms_cubit.dart';

/// Список произвольных форм: перегляд і видалення.
///
/// Редагування поки не передбачено — лише створення (FAB) і видалення.
class CustomFormsScreen extends StatefulWidget {
  const CustomFormsScreen({super.key});

  @override
  State<CustomFormsScreen> createState() => _CustomFormsScreenState();
}

class _CustomFormsScreenState extends State<CustomFormsScreen> {
  final CustomFormsCubit _cubit = Modular.get<CustomFormsCubit>();
  final KeyVaultRepository _keyVault = Modular.get<KeyVaultRepository>();

  @override
  void initState() {
    super.initState();
    // Вантажимо самі, якщо даних ще немає. Сподіватись на dashboard не варто:
    // якщо екран відкрили, а список ще в `Loading` — показувався б вічний
    // спіннер. Якщо ж стан уже `Ready` — зайвий запит не робимо.
    if (_cubit.state is! CustomFormsReady) _cubit.load();
  }

  // Перечитуємо список після повернення з форми створення.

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
                    passwordFor: _keyVault.passwordFor,
                    onDelete: _confirmDelete,
                  ),
          },
        ),
      );
}

/// Список форм: рядок з назвою та кнопкою видалення.
class _FormsList extends StatelessWidget {
  const _FormsList({
    required this.forms,
    required this.passwordFor,
    required this.onDelete,
  });

  final List<CustomForm> forms;

  /// Пароль ключа за його назвою — щоб розшифрувати назву форми.
  final String? Function(String name) passwordFor;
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
        final title = form.name.deciphered(passwordFor);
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
                    Text(
                      title.isEmpty ? 'common.noName'.tr() : title,
                      style: theme.textTheme.bodyMedium,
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
