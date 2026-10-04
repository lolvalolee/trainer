import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../../custom_form_module/cubits/custom_forms/custom_forms_cubit.dart';
import '../../../encryption_keys_module/cubits/encryption_keys_cubit.dart';

/// Головний екран застосунку.
///
/// Поки що порожній: увесь вміст переїхав на окремі екрани (список тренувань —
/// в бічне меню). Тут лишається стартова ініціалізація спільних даних, які
/// потрібні застосунку на всіх екранах.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthCubit _auth = Modular.get<AuthCubit>();
  final EncryptionKeysCubit _keys = Modular.get<EncryptionKeysCubit>();
  final CustomFormsCubit _customForms = Modular.get<CustomFormsCubit>();

  @override
  void initState() {
    super.initState();
    // Профіль уже міг бути завантажений після входу — тоді не дублюємо запит.
    if (_auth.state.user == null) _auth.loadProfile();
    // Ключі потрібні іконці в панелі на всіх екранах — вантажимо одразу.
    _keys.load();
    // Произвольные форми теж потрібні одразу після входу.
    _customForms.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'dashboard.title'.tr(),
        child: const SizedBox.shrink(),
      );
}
