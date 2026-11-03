import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_page.dart';
import '../../../core/settings_cubit.dart';

/// Тема й мова.
///
/// Показує дві речі одразу: спільний кубіт із `CoreModule` для теми — і те, що
/// мову міняє сам `easy_localization` через `context.setLocale`, без нашого
/// стану посередині.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'settings.title'.tr(),
        child: const SettingsBody(),
      );
}

/// Вміст налаштувань застосунку без [AppPage] — щоб вбудувати в таб профілю.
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
          // Вибір групи задає предок RadioGroup, а не кожен пункт окремо:
          // так неможливо випадково лишити два «увімкнених» радіо.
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
