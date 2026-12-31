import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../modules/api_keys_module/api_keys_routes_config.dart';
import '../../modules/builds_module/builds_routes_config.dart';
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

/// The app bar's side menu.
///
/// It leads to the main sections of the app. The items are described as lists,
/// so adding one is a single line rather than a copy of `ListTile`.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) => Drawer(
        // EXPERIMENT: no elevation and no side shadow. A shadowed Material
        // recomposites the layer on every animation frame — on web that could
        // make the drawer slide lag.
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
              // "Training" — an expanding item with its own sub-items.
              ExpansionTile(
                leading: const Icon(Icons.fitness_center),
                title: Text('appDrawer.training'.tr()),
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
              // "Rewards" — an expanding item with its own sub-items.
              ExpansionTile(
                leading: const Icon(Icons.card_giftcard),
                title: Text('appDrawer.rewards'.tr()),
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
              // "Calendar" — an expanding item with its own sub-items.
              ExpansionTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: Text('appDrawer.calendar'.tr()),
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
              // "Personal" — an expanding item with its own sub-items.
              ExpansionTile(
                leading: const Icon(Icons.person_outline),
                title: Text('appDrawer.personal'.tr()),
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
              // "Tools" — an expanding item with its own sub-items.
              ExpansionTile(
                leading: const Icon(Icons.build_outlined),
                title: Text('appDrawer.tools'.tr()),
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

  /// A navigation that closes the menu: the drawer goes first, then the route.
  void _go(BuildContext context, String path) {
    Navigator.of(context).pop();
    Modular.to.pushNamed(path);
  }
}

/// A side menu item.
class _DrawerItem {
  const _DrawerItem(this.icon, this.label, this.route);

  final IconData icon;
  final String label;
  final String route;
}

/// The menu sections. Localisation is read here, while building.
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

/// The sub-items of the "Training" section.
List<_DrawerItem> get _trainingItems => [
      _DrawerItem(
        Icons.event_note_outlined,
        'training.listTitle'.tr(),
        TrainingListRoute().path(),
      ),
      _DrawerItem(
        Icons.fitness_center,
        'exercises.title'.tr(),
        ExercisesListRoute().path(),
      ),
    ];

/// The sub-items of the "Rewards" section.
List<_DrawerItem> get _rewardItems => [
      _DrawerItem(
        Icons.stars_outlined,
        'rewards.pointTypeTitle'.tr(),
        PointTypeListRoute().path(),
      ),
      _DrawerItem(
        Icons.card_giftcard,
        'rewards.titlePlural'.tr(),
        RewardListRoute().path(),
      ),
    ];

/// The sub-items of the "Calendar" section.
List<_DrawerItem> get _calendarItems => [
      _DrawerItem(
        Icons.event_available_outlined,
        'regularEvents.title'.tr(),
        RegularEventsListRoute().path(),
      ),
      _DrawerItem(
        Icons.calendar_month_outlined,
        'calendar.title'.tr(),
        CalendarRoute().path(),
      ),
    ];

/// The sub-items of the "Personal" section.
List<_DrawerItem> get _personalItems => [
      _DrawerItem(
        Icons.toggle_on_outlined,
        'userStatus.title'.tr(),
        UserStatusListRoute().path(),
      ),
    ];

/// The sub-items of the "Tools" section.
List<_DrawerItem> get _toolItems => [
      _DrawerItem(
        Icons.rule_outlined,
        'conditions.title'.tr(),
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
        'apiKeys.title'.tr(),
        ApiKeysListRoute().path(),
      ),
      _DrawerItem(
        Icons.description_outlined,
        'customForms.title'.tr(),
        CustomFormsListRoute().path(),
      ),
      _DrawerItem(
        Icons.build_outlined,
        'builds.title'.tr(),
        BuildsListRoute().path(),
      ),
    ];
