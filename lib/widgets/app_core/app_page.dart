import 'package:flutter/material.dart';

import '../../resources/constants.dart';
import 'account_menu.dart';
import 'app_drawer.dart';

/// The same "frame" for every screen: `Scaffold`, title, padding, safe area.
///
/// The point is not fewer lines but that the padding can be changed in one
/// place and changes everywhere. A screen describes its content only.
///
/// By default the bar on the right shows the account menu (sign out and
/// encryption keys). A screen can pass its own [actions] or switch the menu
/// off through [showAccountMenu] — that is what the login screen does.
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

  /// The content under the title in the bar itself — usually a `TabBar`.
  final PreferredSizeWidget? bottom;
  final Widget? floatingActionButton;
  final bool showAccountMenu;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(title),
          actions: actions ?? (showAccountMenu ? const [AccountMenu()] : null),
          bottom: bottom,
        ),
        // The drawer is only on screens after signing in (the same flag as
        // the account menu): it is not needed on the login screen.
        drawer: showAccountMenu ? const AppDrawer() : null,
        // No scrim under the drawer. The animated scrim made Flutter repaint
        // the whole screen through a translucent black layer every frame — on
        // web that visibly slowed the drawer sliding out (in release too). A
        // transparent colour removes the layer and makes the animation smooth.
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
