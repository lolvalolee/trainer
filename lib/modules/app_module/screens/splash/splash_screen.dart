import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../resources/constants.dart';
import '../../../../resources/theme/app_text_styles.dart';
import '../../../../utils/navigate_mixin.dart';
import '../../../dashboard_module/dashboard_routes_config.dart';
import '../../../login_module/login_routes_config.dart';
import '../../cubits/splash/splash_cubit.dart';

/// The splash. The only screen that decides where to go next.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with NavigateMixin {
  // Modular.get() returns the instance the module declared. The cubit is taken
  // here, not in build(): build runs many times.
  final SplashCubit _cubit = Modular.get<SplashCubit>();

  @override
  void initState() {
    super.initState();
    // App initialisation is already started by `App`, before the router is
    // built. So by the time this screen opens the state may be ready already,
    // while BlocListener reacts to changes only. The current state is checked
    // here instead.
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
        // A listener, not a builder: navigating is a side effect, not drawing.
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

