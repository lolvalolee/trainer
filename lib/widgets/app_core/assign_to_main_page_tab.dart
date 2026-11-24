import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../modules/core/auth_cubit.dart';
import '../../utils/timezone_iso.dart';
import 'datetime_field.dart';

/// The universal "Assign to main page" tab.
///
/// Shows two fields — from and until when the object is visible on the main
/// page (`display_from` / `display_to`). It is a shared building block: the
/// forms of different objects (trainings, habits and so on) put it in rather
/// than copying the same fields every time.
///
/// Self-contained: it keeps its own state and takes the timezone from the
/// user's profile, so a form passes nothing but the initial values (when
/// needed) and a callback for the result.
///
/// It hands out **ready ISO strings with the profile zone offset**
/// (`nullable`), as agreed for every date in the app.
class AssignToMainPageTab extends StatefulWidget {
  const AssignToMainPageTab({
    super.key,
    this.initialFrom,
    this.initialTo,
    required this.onChanged,
  });

  /// The initial `display_from` value (ISO) or `null`.
  final String? initialFrom;

  /// The initial `display_to` value (ISO) or `null`.
  final String? initialTo;

  /// Called on any change: hands out offset ISO strings or `null`.
  final void Function(String? displayFrom, String? displayTo) onChanged;

  @override
  State<AssignToMainPageTab> createState() => _AssignToMainPageTabState();
}

class _AssignToMainPageTabState extends State<AssignToMainPageTab> {
  final AuthCubit _auth = Modular.get<AuthCubit>();

  /// The fields' local dates (no zone). The offset ISO is built when handing
  /// them out.
  DateTime? _from;
  DateTime? _to;

  @override
  void initState() {
    super.initState();
    _from = _parse(widget.initialFrom);
    _to = _parse(widget.initialTo);
  }

  DateTime? _parse(String? iso) => iso == null ? null : DateTime.tryParse(iso);

  /// The profile-zone offset ISO, or `null` when no time is chosen.
  String? _iso(DateTime? value) => value == null
      ? null
      : toIsoWithTimezone(value, _auth.state.user?.timezone);

  /// Reports the current values (offset ISO) to the outside.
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
