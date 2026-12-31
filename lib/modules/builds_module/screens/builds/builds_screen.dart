import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../private_settings_module/cubits/private_settings_cubit.dart';
import '../../cubits/builds_cubit.dart';

/// The frontend fork builds screen.
///
/// There is no resource for the build list yet, so the list is empty; the
/// button in the bar starts a build.
///
/// A build needs both the user's `nickname` (the fork subdomain) and the
/// `frontend_fork` address, so the button is disabled while either is missing.
class BuildsScreen extends StatefulWidget {
  const BuildsScreen({super.key});

  @override
  State<BuildsScreen> createState() => _BuildsScreenState();
}

class _BuildsScreenState extends State<BuildsScreen> {
  final BuildsCubit _cubit = Modular.get<BuildsCubit>();
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final PrivateSettingsCubit _settings = Modular.get<PrivateSettingsCubit>();

  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The private settings are a singleton, so a load is only needed when
    // nobody has read them yet (the profile is loaded at sign-in).
    if (_settings.state is! PrivateSettingsReady) _settings.load();
  }

  /// Whether the build can be started: a fork needs the user's `nickname` and
  /// the `frontend_fork` address.
  bool get _canBuild {
    final nickname = _auth.state.user?.nickname?.trim() ?? '';
    final state = _settings.state;
    final fork = state is PrivateSettingsReady
        ? state.settings.frontendFork?.trim() ?? ''
        : '';
    return nickname.isNotEmpty && fork.isNotEmpty;
  }

  Future<void> _startBuild() async {
    if (_busy || !_canBuild) return;
    setState(() => _busy = true);
    final ok = await _cubit.startBuild();
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      AppNotice.success('builds.started'.tr());
    } else {
      AppNotice.error(_cubit.takeError() ?? 'common.unknownError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
        bloc: _auth,
        builder: (context, authState) =>
            BlocBuilder<PrivateSettingsCubit, PrivateSettingsState>(
          bloc: _settings,
          builder: (context, settingsState) {
            final canBuild = _canBuild;
            return AppPage(
              title: 'builds.title'.tr(),
              actions: [
                TextButton.icon(
                  onPressed: _busy || !canBuild ? null : _startBuild,
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.build_outlined),
                  label: Text('builds.start'.tr()),
                ),
              ],
              child: AppMessage(
                icon: Icons.build_outlined,
                title: 'builds.empty'.tr(),
                subtitle: canBuild ? null : 'builds.noFork'.tr(),
              ),
            );
          },
        ),
      );
}
