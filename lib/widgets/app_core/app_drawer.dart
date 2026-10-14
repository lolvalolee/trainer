import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../modules/dashboard_module/dashboard_routes_config.dart';
import '../../modules/exercises_module/exercises_routes_config.dart';
import '../../modules/habits_module/habits_routes_config.dart';
import '../../modules/regular_events_module/regular_events_routes_config.dart';
import '../../modules/settings_module/settings_routes_config.dart';
import '../../modules/training_module/training_routes_config.dart';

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
        Icons.event_note_outlined,
        'training.listTitle'.tr(),
        TrainingListRoute().path(),
      ),
      _DrawerItem(
        Icons.fitness_center,
        'exercises.title'.tr(),
        ExercisesListRoute().path(),
      ),
      _DrawerItem(
        Icons.repeat_outlined,
        'habits.title'.tr(),
        HabitsListRoute().path(),
      ),
      _DrawerItem(
        Icons.event_available_outlined,
        'regularEvents.title'.tr(),
        RegularEventsListRoute().path(),
      ),
      _DrawerItem(
        Icons.settings_outlined,
        'settings.title'.tr(),
        SettingsRoute().path(),
      ),
    ];
