import 'package:flutter/material.dart';

import '../../../../widgets/app_core/app_page.dart';

/// Головний екран застосунку.
///
/// Поки що порожній — каркас під майбутній вміст. Сюди веде заставка після
/// ініціалізації (а згодом — після успішного входу).
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) => const AppPage(
        title: 'Dashboard',
        child: SizedBox.shrink(),
      );
}
