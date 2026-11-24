import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../domain/models/private_settings.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../private_settings_module/cubits/private_settings_cubit.dart';
import '../settings/settings_screen.dart';
import '../../../../widgets/app_core/submit_button.dart';

/// The user profile in three tabs: profile, private settings and app settings.
///
/// The profile and the private settings are saved by their own button
/// (`PATCH /api/profile/` and `PATCH /api/private-settings/`); the app settings
/// (theme, language) apply immediately.
class ProfileEditScreen extends StatelessWidget {
  const ProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: AppPage(
          title: 'settings.profile'.tr(),
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: 'settings.profile'.tr()),
                  Tab(text: 'settings.privateSettings'.tr()),
                  Tab(text: 'common.settings'.tr()),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _ProfileTab(),
                    _PrivateSettingsTab(),
                    _AppSettingsTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

/// The profile tab: profile fields and their own save button.
///
/// The fields follow the `PATCH /api/profile/` contract:
/// - `first_name`, `last_name` — text;
/// - `telegram_nickname` — text;
/// - `timezone` — a pick from the `timezone` zone list;
/// - `language` — a language pick (`uk`, `en`, `ru`);
/// - `image` — the current one is shown; replacing the file is not supported
///   yet (there is no file picker package), so the field stays unchanged.
class _ProfileTab extends StatefulWidget {
  const _ProfileTab();

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab>
    with AutomaticKeepAliveClientMixin {
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// The languages the app actually supports.
  static const List<String> _languages = ['uk', 'en', 'ru'];

  late final TextEditingController _firstName;
  late final TextEditingController _lastName;
  late final TextEditingController _telegram;

  String? _timezone;
  String? _language;

  bool _saving = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final user = _auth.state.user;
    _firstName = TextEditingController(text: user?.firstName ?? '');
    _lastName = TextEditingController(text: user?.lastName ?? '');
    _telegram = TextEditingController(text: user?.telegramNickname ?? '');
    _timezone = user?.timezone;
    _language = user?.language;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _telegram.dispose();
    super.dispose();
  }

  /// An empty string is sent as `null`, so the server resets the field.
  String? _orNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await _auth.updateProfile(
      firstName: _firstName.text.trim(),
      lastName: _lastName.text.trim(),
      telegramNickname: _telegramValue,
      timezone: _timezone,
      language: _language,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      AppNotice.success('settings.profileSaved'.tr());
    } else {
      AppNotice.error(
        _auth.state.error ?? 'settings.profileSaveError'.tr(),
      );
    }
  }

  /// `telegram_nickname`: an empty string (or whitespace only) becomes `null`,
  /// so the server resets the field instead of storing an empty string.
  String? get _telegramValue => _orNull(_telegram.text);

  /// The full URL of the current profile image (the server sends a relative
  /// path).
  String? get _imageUrl {
    final image = _auth.state.user?.image;
    if (image == null || image.isEmpty) return null;
    if (image.startsWith('http://') || image.startsWith('https://')) {
      return image;
    }
    return '${_auth.baseUrl}$image';
  }

  /// The `timezone` zone list. Guarded against an uninitialised database.
  List<String> get _zones {
    try {
      return tz.timeZoneDatabase.locations.keys.toList()..sort();
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocBuilder<AuthCubit, AuthState>(
      bloc: _auth,
      builder: (context, state) {
        // The chosen zone may be missing from the list (uninitialised
        // database) — it is added so the dropdown does not crash on an unknown
        // value.
        final zoneItems = {
          if (_timezone != null) _timezone!,
          ..._zones,
        }.toList();

        return Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Avatar(imageUrl: _imageUrl),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _firstName,
                      decoration: InputDecoration(
                        labelText: 'settings.firstName'.tr(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _lastName,
                      decoration: InputDecoration(
                        labelText: 'settings.lastName'.tr(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _telegram,
                      decoration: InputDecoration(
                        labelText: 'settings.telegramNick'.tr(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _timezone,
                      items: [
                        for (final zone in zoneItems)
                          DropdownMenuItem(value: zone, child: Text(zone)),
                      ],
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'settings.timezone'.tr(),
                      ),
                      onChanged: zoneItems.isEmpty
                          ? null
                          : (v) => setState(() => _timezone = v),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _language,
                      items: [
                        for (final lang in _languages)
                          DropdownMenuItem(value: lang, child: Text(lang)),
                      ],
                      decoration: InputDecoration(
                        labelText: 'settings.language'.tr(),
                      ),
                      onChanged: (v) => setState(() => _language = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SubmitButton(
              label: 'common.save'.tr(),
              saving: _saving || state.busy,
              onPressed: _saving || state.busy ? null : _save,
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}

/// The private settings tab: editing the single record with its own button.
class _PrivateSettingsTab extends StatefulWidget {
  const _PrivateSettingsTab();

  @override
  State<_PrivateSettingsTab> createState() => _PrivateSettingsTabState();
}

class _PrivateSettingsTabState extends State<_PrivateSettingsTab>
    with AutomaticKeepAliveClientMixin {
  final PrivateSettingsCubit _cubit = Modular.get<PrivateSettingsCubit>();

  final _handlerRepo = TextEditingController();
  bool _busy = false;

  /// Whether the field was already filled from the server, so repeated `Ready`
  /// states (e.g. after saving) do not overwrite what was typed.
  bool _prefilled = false;

  @override
  bool get wantKeepAlive => true;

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

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _cubit.save(handlerRepo: _handlerRepo.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      AppNotice.success('common.saved'.tr());
    } else {
      // The server's text; no wording of our own.
      AppNotice.error(
        _cubit.takeSaveError() ?? 'common.unknownError'.tr(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocBuilder<PrivateSettingsCubit, PrivateSettingsState>(
      bloc: _cubit,
      builder: (context, state) => switch (state) {
        PrivateSettingsLoading() => const Center(
            child: CircularProgressIndicator(),
          ),
        PrivateSettingsFailed(:final message) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _cubit.load,
                  child: Text('common.retry'.tr()),
                ),
              ],
            ),
          ),
        PrivateSettingsReady(:final settings) => _form(settings),
      },
    );
  }

  Widget _form(PrivateSettings settings) {
    _prefillOnce(settings.handlerRepo);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 24),
            children: [
              TextField(
                controller: _handlerRepo,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: 'settings.handlerRepo'.tr(),
                  hintText: 'owner/repository',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'settings.handlerRepoHint'.tr(),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SubmitButton(
          label: 'common.save'.tr(),
          saving: _busy,
          onPressed: _busy ? null : _save,
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// The app settings tab: theme and language.
///
/// Reuses [SettingsBody] — the content without [AppPage], so it embeds into a
/// tab cleanly.
class _AppSettingsTab extends StatelessWidget {
  const _AppSettingsTab();

  @override
  Widget build(BuildContext context) => const SettingsBody();
}

/// The round profile image, or a placeholder when there is none.
class _Avatar extends StatelessWidget {
  const _Avatar({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    return Center(
      child: CircleAvatar(
        radius: 48,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        backgroundImage: url == null ? null : NetworkImage(url),
        child: url == null ? const Icon(Icons.person, size: 48) : null,
      ),
    );
  }
}
