import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../modules/core/auth_cubit.dart';
import '../../utils/timezone_iso.dart';
import 'datetime_field.dart';

/// Універсальний таб «Assign to main page».
///
/// Показує два поля — з якого й до якого часу обʼєкт видно на головній
/// (`display_from` / `display_to`). Це спільний будівельний блок: його
/// вставляють у форми різних обʼєктів (тренування, звички тощо), щоб не
/// копіювати ті самі поля щоразу.
///
/// Самодостатній: тримає власне стан і бере таймзону з профілю користувача,
/// тож форма нічого не передає, крім початкових значень (за потреби) й
/// колбека для результату.
///
/// Назовні віддає **готові ISO-рядки з офсетом** зони профілю (`nullable`),
/// як і домовлено для всіх дат у застосунку.
class AssignToMainPageTab extends StatefulWidget {
  const AssignToMainPageTab({
    super.key,
    this.initialFrom,
    this.initialTo,
    required this.onChanged,
  });

  /// Початкове значення `display_from` (ISO) або `null`.
  final String? initialFrom;

  /// Початкове значення `display_to` (ISO) або `null`.
  final String? initialTo;

  /// Викликається на будь-яку зміну: віддає ISO-рядки з офсетом або `null`.
  final void Function(String? displayFrom, String? displayTo) onChanged;

  @override
  State<AssignToMainPageTab> createState() => _AssignToMainPageTabState();
}

class _AssignToMainPageTabState extends State<AssignToMainPageTab> {
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// Локальні дати полів (без зони). ISO з офсетом будуємо під час віддачі.
  DateTime? _from;
  DateTime? _to;

  @override
  void initState() {
    super.initState();
    _from = _parse(widget.initialFrom);
    _to = _parse(widget.initialTo);
  }

  DateTime? _parse(String? iso) => iso == null ? null : DateTime.tryParse(iso);

  /// ISO з офсетом зони профілю або `null`, якщо час не обрано.
  String? _iso(DateTime? value) =>
      value == null ? null : toIsoWithTimezone(value, _auth.state.user?.timezone);

  /// Повідомляє назовні поточні значення (ISO з офсетом).
  void _notify() => widget.onChanged(_iso(_from), _iso(_to));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DateTimeField(
              label: 'assignToMainPage.displayFrom'.tr(),
              value: _from?.toIso8601String() ?? '',
              onChanged: (v) => setState(() {
                _from = DateTime.tryParse(v);
                _notify();
              }),
            ),
            const SizedBox(height: 16),
            DateTimeField(
              label: 'assignToMainPage.displayTo'.tr(),
              value: _to?.toIso8601String() ?? '',
              onChanged: (v) => setState(() {
                _to = DateTime.tryParse(v);
                _notify();
              }),
            ),
          ],
        ),
      );
}
