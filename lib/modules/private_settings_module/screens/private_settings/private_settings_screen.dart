import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/private_settings.dart';
import '../../../../widgets/app_core/app_button.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/private_settings_cubit.dart';

/// The private settings screen.
///
/// There is only one record per user, so the screen shows a single field
/// (`handler_repo`) and saves it. Creating and deleting are not provided —
/// editing only.
class PrivateSettingsScreen extends StatefulWidget {
  const PrivateSettingsScreen({super.key});

  @override
  State<PrivateSettingsScreen> createState() => _PrivateSettingsScreenState();
}

class _PrivateSettingsScreenState extends State<PrivateSettingsScreen> {
  final PrivateSettingsCubit _cubit = Modular.get<PrivateSettingsCubit>();

  final _handlerRepo = TextEditingController();
  bool _busy = false;

  /// Whether the field has already been filled with the server value.
  ///
  /// Needed so that repeated `Ready` states (after a save, say) do not
  /// overwrite what the user is editing right now.
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  @override
  void dispose() {
    _handlerRepo.dispose();
    super.dispose();
  }

  void _prefillOnce(String value) {
    if (_prefilled) return;
    _prefilled = true;
    _handlerRepo.text = value;
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _cubit.save(handlerRepo: _handlerRepo.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('privateSettings.saved'.tr())),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('common.unknownError'.tr())),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'privateSettings.title'.tr(),
        child: BlocBuilder<PrivateSettingsCubit, PrivateSettingsState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            PrivateSettingsLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            PrivateSettingsFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            PrivateSettingsReady(:final settings) => _buildForm(settings),
          },
        ),
      );

  Widget _buildForm(PrivateSettings settings) {
    _prefillOnce(settings.handlerRepo);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 24),
      children: [
        TextField(
          controller: _handlerRepo,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: 'privateSettings.handlerRepo'.tr(),
            hintText: 'owner/repository',
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'privateSettings.handlerRepoHint'.tr(),
          style: Theme.of(context).textTheme.labelSmall,
        ),
        const SizedBox(height: 32),
        AppButton(
          label: 'common.save'.tr(),
          busy: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
