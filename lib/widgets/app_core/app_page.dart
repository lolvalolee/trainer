import 'package:flutter/material.dart';

import '../../resources/constants.dart';

/// Однакова «рамка» для кожного екрана: `Scaffold`, заголовок, відступи,
/// безпечна зона.
///
/// Сенс не в економії рядків, а в тому, що відступ можна змінити в одному
/// місці й він зміниться скрізь. Екран описує лише свій вміст.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.floatingActionButton,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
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
