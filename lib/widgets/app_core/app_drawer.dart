import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../modules/api_keys_module/api_keys_routes_config.dart';
import '../../modules/calendar_module/calendar_routes_config.dart';
import '../../modules/conditions_module/conditions_routes_config.dart';
import '../../modules/custom_form_module/custom_form_routes_config.dart';
import '../../modules/dashboard_module/dashboard_routes_config.dart';
import '../../modules/encryption_keys_module/encryption_keys_routes_config.dart';
import '../../modules/exercises_module/exercises_routes_config.dart';
import '../../modules/habits_module/habits_routes_config.dart';
import '../../modules/point_type_module/point_type_routes_config.dart';
import '../../modules/regular_events_module/regular_events_routes_config.dart';
import '../../modules/reward_module/reward_routes_config.dart';
import '../../modules/scripts_module/scripts_routes_config.dart';
import '../../modules/training_module/training_routes_config.dart';
import '../../modules/user_status_module/user_status_routes_config.dart';

/// Бокове меню верхньої панелі.
///
/// Веде на головні розділи застосунку. Пункти описані списком, щоб додати
/// новий було однією строчкою, а не копією `ListTile`.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) => Drawer(
        // ПРОБНО: без висоти й бокової тіні. Тіньовий Material перекомпоновує
        // шар щокадру анімації — на web це могло гальмувати виїзд меню.
        elevation: 0,
        shape: const Border(),
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              for (final item in _items)
                ListTile(
                  leading: Icon(item.icon),
                  title: Text(item.label),
                  onTap: () => _go(context, item.route),
                ),
              // «Тренировки» — розкривний пункт із власними підпунктами.
              ExpansionTile(
                leading: const Icon(Icons.fitness_center),
                title: const Text('Тренировки'),
                childrenPadding: const EdgeInsets.only(left: 16),
                children: [
                  for (final item in _trainingItems)
                    ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () => _go(context, item.route),
                    ),
                ],
              ),
              // «Награды» — розкривний пункт із власними підпунктами.
              ExpansionTile(
                leading: const Icon(Icons.card_giftcard),
                title: const Text('Награды'),
                childrenPadding: const EdgeInsets.only(left: 16),
                children: [
                  for (final item in _rewardItems)
                    ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () => _go(context, item.route),
                    ),
                ],
              ),
              // «Календар» — розкривний пункт із власними підпунктами.
              ExpansionTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text('Календарь'),
                childrenPadding: const EdgeInsets.only(left: 16),
                children: [
                  for (final item in _calendarItems)
                    ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () => _go(context, item.route),
                    ),
                ],
              ),
              // «Личное» — розкривний пункт із власними підпунктами.
              ExpansionTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Личное'),
                childrenPadding: const EdgeInsets.only(left: 16),
                children: [
                  for (final item in _personalItems)
                    ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () => _go(context, item.route),
                    ),
                ],
              ),
              // «Інструменти» — розкривний пункт із власними підпунктами.
              ExpansionTile(
                leading: const Icon(Icons.build_outlined),
                title: const Text('Інструменти'),
                childrenPadding: const EdgeInsets.only(left: 16),
                children: [
                  for (final item in _toolItems)
                    ListTile(
                      leading: Icon(item.icon),
                      title: Text(item.label),
                      onTap: () => _go(context, item.route),
                    ),
                ],
              ),
            ],
          ),
        ),
      );

  /// Перехід із закриттям меню: спершу ховаємо drawer, потім навігуємо.
  void _go(BuildContext context, String path) {
    Navigator.of(context).pop();
    Modular.to.pushNamed(path);
  }
}

/// Пункт бокового меню.
class _DrawerItem {
  const _DrawerItem(this.icon, this.label, this.route);

  final IconData icon;
  final String label;
  final String route;
}

/// Розділи меню. Локалізацію читаємо тут — під час побудови.
List<_DrawerItem> get _items => [
      _DrawerItem(
        Icons.home_outlined,
        'dashboard.title'.tr(),
        DashboardRoute().path(),
      ),
      _DrawerItem(
        Icons.repeat_outlined,
        'habits.title'.tr(),
        HabitsListRoute().path(),
      ),
    ];

/// Підпункти розділу «Тренировки».
List<_DrawerItem> get _trainingItems => [
      _DrawerItem(
        Icons.event_note_outlined,
        'Список тренировок',
        TrainingListRoute().path(),
      ),
      _DrawerItem(
        Icons.fitness_center,
        'Упражнения',
        ExercisesListRoute().path(),
      ),
    ];

/// Підпункти розділу «Награды».
List<_DrawerItem> get _rewardItems => [
      _DrawerItem(
        Icons.stars_outlined,
        'Point type',
        PointTypeListRoute().path(),
      ),
      _DrawerItem(
        Icons.card_giftcard,
        'Список',
        RewardListRoute().path(),
      ),
    ];

/// Підпункти розділу «Календар».
List<_DrawerItem> get _calendarItems => [
      _DrawerItem(
        Icons.event_available_outlined,
        'regularEvents.title'.tr(),
        RegularEventsListRoute().path(),
      ),
      _DrawerItem(
        Icons.calendar_month_outlined,
        'События',
        CalendarRoute().path(),
      ),
    ];

/// Підпункти розділу «Личное».
List<_DrawerItem> get _personalItems => [
      _DrawerItem(
        Icons.toggle_on_outlined,
        'Статус',
        UserStatusListRoute().path(),
      ),
    ];

/// Підпункти розділу «Інструменти».
List<_DrawerItem> get _toolItems => [
      _DrawerItem(
        Icons.rule_outlined,
        'Условия',
        ConditionsListRoute().path(),
      ),
      _DrawerItem(
        Icons.vpn_key_outlined,
        'encryptionKeys.title'.tr(),
        EncryptionKeysListRoute().path(),
      ),
      _DrawerItem(
        Icons.code,
        'scripts.title'.tr(),
        ScriptsListRoute().path(),
      ),
      _DrawerItem(
        Icons.key_outlined,
        'API ключі',
        ApiKeysListRoute().path(),
      ),
      _DrawerItem(
        Icons.description_outlined,
        'customForms.title'.tr(),
        CustomFormsListRoute().path(),
      ),
    ];

