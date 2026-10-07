import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../resources/constants.dart';
import '../../../../resources/theme/app_text_styles.dart';
import '../../../../utils/navigate_mixin.dart';
import '../../../dashboard_module/dashboard_routes_config.dart';
import '../../../login_module/login_routes_config.dart';
import '../../cubits/splash/splash_cubit.dart';

/// Заставка. Єдиний екран, який сам вирішує, куди йти далі.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with NavigateMixin {
  // Modular.get() дістає екземпляр, який оголовив модуль. Кубіт створюється
  // тут, а не в build(): build викликається багато разів.
  final SplashCubit _cubit = Modular.get<SplashCubit>();

  @override
  void initState() {
    super.initState();
    // Ініціалізацію застосунку вже запускає `App` — ще до побудови роутера.
    // Тож на момент відкриття цього екрана стан може бути вже готовим, а
    // BlocListener реагує лише на зміни. Тому перевіряємо поточний стан самі.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _cubit.state is SplashReady) {
        _goNext(_cubit.state as SplashReady);
      }
    });
  }

  void _goNext(SplashReady state) => navigateReplaceAll(
        state.isLoggedIn ? DashboardRoute() : LoginRoute(),
      );

  @override
  Widget build(BuildContext context) => BlocListener<SplashCubit, SplashState>(
        bloc: _cubit,
        // listener, а не builder: перехід — це побічний ефект, а не малювання.
        listener: (context, state) {
          if (state is! SplashReady) return;
          _goNext(state);
        },
        child: const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(appName, style: AppTextStyles.title),
                SizedBox(height: 24),
                CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      );
}

