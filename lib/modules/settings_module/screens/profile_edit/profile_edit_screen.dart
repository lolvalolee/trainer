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

/// Профіль користувача у трьох табах: «Профіль», «Приватні налаштування»
/// і «Налаштування».
///
/// Профіль і приватні налаштування зберігаються власною кнопкою
/// (`PATCH /api/profile/` і `PATCH /api/private-settings/`); налаштування
/// застосунку (тема, мова) застосовуються одразу.
class ProfileEditScreen extends StatelessWidget {
  const ProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context) => const DefaultTabController(
        length: 3,
        child: AppPage(
          title: 'Профіль',
          child: Column(
            children: [
              TabBar(
                tabs: [
                  Tab(text: 'Профіль'),
                  Tab(text: 'Приватні налаштування'),
                  Tab(text: 'Налаштування'),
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

/// Таб «Профіль»: поля профілю та власна кнопка «Зберегти».
///
/// Поля відповідають контракту `PATCH /api/profile/`:
/// - `first_name`, `last_name` — текстові;
/// - `telegram_nickname` — текстовий;
/// - `timezone` — вибір зі списку зон `timezone`;
/// - `language` — вибір мови (`uk`, `en`, `ru`);
/// - `image` — показати поточне; заміна файлу поки не підтримується (немає
///   пакета вибору файлів), тому поле лишається без змін.
class _ProfileTab extends StatefulWidget {
  const _ProfileTab();

  @override
  State<_ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<_ProfileTab>
    with AutomaticKeepAliveClientMixin {
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// Мови, які реально підтримує застосунок.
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

  /// Порожній рядок шлемо як `null`, щоб сервер скидав поле.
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
      AppNotice.success('Профіль збережено');
    } else {
      AppNotice.error(_auth.state.error ?? 'Не вдалося зберегти профіль');
    }
  }

  /// `telegram_nickname`: порожній рядок (або лише пробіли) перетворюємо на
  /// `null`, щоб сервер скидав поле, а не зберігав порожній рядок.
  String? get _telegramValue => _orNull(_telegram.text);

  /// Повний URL поточного зображення профілю (сервер віддає відносний шлях).
  String? get _imageUrl {
    final image = _auth.state.user?.image;
    if (image == null || image.isEmpty) return null;
    if (image.startsWith('http://') || image.startsWith('https://')) {
      return image;
    }
    return '${_auth.baseUrl}$image';
  }

  /// Список зон `timezone`. Захищено від випадку, коли базу не ініціалізовано.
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
        // Обрана зона могла не потрапити до списку (база не ініціалізована) —
        // тоді додаємо її, щоб Dropdown не впав на невідомому значенні.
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
                      decoration: const InputDecoration(labelText: "Ім'я"),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _lastName,
                      decoration: const InputDecoration(labelText: 'Прізвище'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _telegram,
                      decoration:
                          const InputDecoration(labelText: 'Telegram нік'),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _timezone,
                      items: [
                        for (final zone in zoneItems)
                          DropdownMenuItem(value: zone, child: Text(zone)),
                      ],
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Часовий пояс'),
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
                      decoration: const InputDecoration(labelText: 'Мова'),
                      onChanged: (v) => setState(() => _language = v),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _saving || state.busy ? null : _save,
                child: _saving || state.busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Зберегти'),
              ),
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}

/// Таб «Приватні налаштування»: редагування єдиного запису з власною кнопкою.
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

  /// Чи вже заповнили поле значенням із сервера, щоб повторні `Ready`-стани
  /// (напр. після збереження) не перезаписували введене.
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
      AppNotice.success('Збережено');
    } else {
      // Текст с сервера, своей фразы не придумываем.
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
                  child: const Text('Повторити'),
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
                decoration: const InputDecoration(
                  labelText: 'Репозиторій обробників',
                  hintText: 'owner/repository',
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Шлях git-репозиторію у форматі owner/repository',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _save,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Зберегти'),
          ),
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Таб «Налаштування»: тема й мова застосунку.
///
/// Переиспользує [SettingsBody] — вміст без [AppPage], тож він спокійно
/// вбудовується в таб.
class _AppSettingsTab extends StatelessWidget {
  const _AppSettingsTab();

  @override
  Widget build(BuildContext context) => const SettingsBody();
}

/// Кругле зображення профілю або заглушка, якщо картинки немає.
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
