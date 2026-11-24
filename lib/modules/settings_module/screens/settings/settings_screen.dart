import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_page.dart';
import '../../../core/settings_cubit.dart';

/// Theme and language.
///
/// It shows two things at once: the shared cubit from `CoreModule` for the
/// theme — and the fact that the language is changed by `easy_localization`
/// itself through `context.setLocale`, with no state of ours in between.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'settings.title'.tr(),
        child: const SettingsBody(),
      );
}

/// The app settings content without [AppPage], so it can be embedded in the
/// profile tab.
class SettingsBody extends StatelessWidget {
  const SettingsBody({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = Modular.get<SettingsCubit>();

    return BlocBuilder<SettingsCubit, SettingsState>(
      bloc: cubit,
      builder: (context, state) => ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          SwitchListTile(
            title: Text('settings.darkMode'.tr()),
            value: state.settings.darkMode,
            onChanged: (_) => cubit.toggleDarkMode(),
          ),
          const Divider(height: 32),
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Text(
              'settings.language'.tr(),
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          // The selection is owned by the enclosing RadioGroup, not by each
          // item, so two "on" radios cannot be left by accident.
          RadioGroup<String>(
            groupValue: context.locale.languageCode,
            onChanged: (code) {
              if (code != null) context.setLocale(Locale(code));
            },
            child: Column(
              children: [
                for (final locale in context.supportedLocales)
                  RadioListTile<String>(
                    title: Text('settings.lang.${locale.languageCode}'.tr()),
                    value: locale.languageCode,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
