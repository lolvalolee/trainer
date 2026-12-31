import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../../domain/models/notification_transport.dart';
import '../../../../domain/models/private_settings.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../../widgets/app_core/transports_multi_select.dart';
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
/// - `timezone` — an autocomplete field over the `timezone` zone list;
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
  late final TextEditingController _nickname;
  late final TextEditingController _timezone;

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
    _nickname = TextEditingController(text: user?.nickname ?? '');
    _timezone = TextEditingController(text: user?.timezone ?? '');
    _language = user?.language;
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();
    _telegram.dispose();
    _nickname.dispose();
    _timezone.dispose();
    super.dispose();
  }

  /// An empty string is sent as `null`, so the server resets the field.
  String? _orNull(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!_nicknameValid) {
      AppNotice.error('settings.nicknameInvalid'.tr());
      return;
    }
    setState(() => _saving = true);
    final ok = await _auth.updateProfile(
      firstName: _firstName.text.trim(),
      lastName: _lastName.text.trim(),
      telegramNickname: _telegramValue,
      nickname: _nicknameValue,
      timezone: _timezoneValue,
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

  /// `nickname`: latin letters, digits, `-` and `_`. An empty string becomes
  /// `null` (the server resets the field); anything else is refused before
  /// the request is made.
  static final RegExp _nicknamePattern = RegExp(r'^[a-z0-9_-]+$');

  String? get _nicknameValue => _orNull(_nickname.text);

  bool get _nicknameValid {
    final value = _nicknameValue;
    return value == null || _nicknamePattern.hasMatch(value);
  }

  /// `timezone`: an empty field is sent as `null`, so the server resets the
  /// zone. When the zone list is available, only a known zone name is
  /// accepted — an arbitrary string would be stored and silently break the
  /// datetime offsets. An uninitialised database (an empty list) leaves the
  /// value alone instead of wiping it.
  String? get _timezoneValue {
    final trimmed = _timezone.text.trim();
    if (trimmed.isEmpty) return null;
    final zones = _zones;
    if (zones.isEmpty || zones.contains(trimmed)) return trimmed;
    return _auth.state.user?.timezone;
  }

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
                    TextField(
                      controller: _nickname,
                      autocorrect: false,
                      decoration: InputDecoration(
                        labelText: 'settings.nickname'.tr(),
                        hintText: 'nickname',
                      ),
                    ),
                    const SizedBox(height: 16),
                    _TimezoneAutocomplete(
                      controller: _timezone,
                      zones: _zones,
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

/// Autocomplete for the profile `timezone` field.
///
/// The zone list is the `timezone` package database — a few hundred names like
/// `Europe/Kyiv`. While typing, the dropdown shows the matching zones
/// (case-insensitive substring match); tapping one fills the field. The text
/// itself is free to edit — the value is validated on save, not while typing,
/// so a half-typed name does not wipe the choice.
class _TimezoneAutocomplete extends StatefulWidget {
  const _TimezoneAutocomplete({
    required this.controller,
    required this.zones,
  });

  /// The text controller of the field (the zone name, or empty).
  final TextEditingController controller;

  /// The zone names to suggest.
  final List<String> zones;

  @override
  State<_TimezoneAutocomplete> createState() => _TimezoneAutocompleteState();
}

class _TimezoneAutocompleteState extends State<_TimezoneAutocomplete> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  /// The zones matching [query]. The query is matched case-insensitively by
  /// substring; an empty query offers everything (the first ones show while
  /// the field is only focused).
  Iterable<String> _options(TextEditingValue value) {
    final query = value.text.trim().toLowerCase();
    return [
      for (final zone in widget.zones)
        if (query.isEmpty || zone.toLowerCase().contains(query)) zone,
    ];
  }

  @override
  Widget build(BuildContext context) => Autocomplete<String>(
        // The parent's controller is the source of truth: the field is read on
        // save from it, and the selection from the list lands in it. Both
        // must be passed together — RawAutocomplete requires a focus node when
        // a controller is given.
        textEditingController: widget.controller,
        focusNode: _focusNode,
        displayStringForOption: (zone) => zone,
        optionsBuilder: _options,
        onSelected: (zone) => widget.controller.text = zone,
        fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
            TextField(
              controller: controller,
              focusNode: focusNode,
              autocorrect: false,
              onSubmitted: (_) => onSubmitted(),
              decoration: InputDecoration(
                labelText: 'settings.timezone'.tr(),
                hintText: 'Europe/Kyiv',
                suffixIcon: const Icon(Icons.search),
              ),
            ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280, maxWidth: 360),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final zone = options.elementAt(index);
                  return ListTile(
                    dense: true,
                    title: Text(zone),
                    onTap: () => onSelected(zone),
                  );
                },
              ),
            ),
          ),
        ),
      );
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
  final _frontendFork = TextEditingController();
  bool _busy = false;

  /// The chosen notification transport ids (kept in the order of the tap).
  final List<int> _transports = [];

  /// All notification transports from the directory.
  List<NotificationTransport> _transportOptions = const [];

  /// Whether the field was already filled from the server, so repeated `Ready`
  /// states (e.g. after saving) do not overwrite what was typed.
  bool _prefilled = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _cubit.load();
    _loadTransports();
  }

  @override
  void dispose() {
    _handlerRepo.dispose();
    _frontendFork.dispose();
    super.dispose();
  }

  Future<void> _loadTransports() async {
    final transports = await _cubit.loadTransports();
    if (!mounted) return;
    setState(() => _transportOptions = transports);
  }

  void _prefillOnce(PrivateSettings settings) {
    if (_prefilled) return;
    _prefilled = true;
    _handlerRepo.text = settings.handlerRepo;
    _frontendFork.text = settings.frontendFork ?? '';
    _transports
      ..clear()
      ..addAll(settings.notificationTransport);
  }

  /// An empty string is sent as `null`, so the server clears the field.
  String? get _frontendForkOrNull {
    final trimmed = _frontendFork.text.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Toggles a transport: adds it (at the end) or removes it.
  void _toggleTransport(NotificationTransport transport) {
    setState(() {
      if (_transports.contains(transport.id)) {
        _transports.remove(transport.id);
      } else {
        _transports.add(transport.id);
      }
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await _cubit.save(
      handlerRepo: _handlerRepo.text.trim(),
      notificationTransport: _transports,
      frontendFork: _frontendForkOrNull,
    );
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
    _prefillOnce(settings);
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
              const SizedBox(height: 16),
              TextField(
                controller: _frontendFork,
                autocorrect: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: 'privateSettings.frontendFork'.tr(),
                  hintText: 'owner/repository',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'privateSettings.frontendForkHint'.tr(),
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 16),
              TransportsMultiSelect(
                label: 'privateSettings.notificationTransport'.tr(),
                options: _transportOptions,
                selected: _transports,
                onToggle: _toggleTransport,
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
