import 'package:flutter/material.dart';

import '../../resources/constants.dart';
import 'account_menu.dart';
import 'app_drawer.dart';

/// Однакова «рамка» для кожного екрана: `Scaffold`, заголовок, відступи,
/// безпечна зона.
///
/// Сенс не в економії рядків, а в тому, що відступ можна змінити в одному
/// місці й він зміниться скрізь. Екран описує лише свій вміст.
///
/// За замовчуванням у панелі праворуч показується меню акаунта (вихід і
/// ключі шифрування). Екран може передати власні [actions] або вимкнути меню
/// через [showAccountMenu] — так робить екран входу.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.bottom,
    this.floatingActionButton,
    this.showAccountMenu = true,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;

  /// Вміст під заголовком у самій панелі — зазвичай `TabBar`.
  final PreferredSizeWidget? bottom;
  final Widget? floatingActionButton;
  final bool showAccountMenu;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: actions ??
              (showAccountMenu ? const [AccountMenu()] : null),
          bottom: bottom,
        ),
        // Бокове меню — лише на екранах після входу (той самий прапорець, що
        // й меню акаунта): на вході воно не потрібне.
        drawer: showAccountMenu ? const AppDrawer() : null,
        // Без затемнення під меню. Анімований scrim змушував Flutter щокадру
        // перемальовувати весь екран крізь прозорий чорний шар — на web це
        // помітно гальмувало виїзд drawer (і в release теж). Прозорий колір
        // прибирає цей шар і робить анімацію плавною.
        drawerScrimColor: Colors.transparent,
        floatingActionButton: floatingActionButton,
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: screenPadding),
            child: child,
          ),
        ),
      );
}
