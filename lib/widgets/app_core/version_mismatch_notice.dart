import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

/// A persistent band warning about a frontend/backend version mismatch.
///
/// It is shown under every screen until the user dismisses it: [AppNotice]
/// disappears after three seconds, while "the client and the server are of
/// different versions" is a state, not an event, and it must not vanish.
class VersionMismatchNotice extends StatelessWidget {
  const VersionMismatchNotice({
    super.key,
    required this.appVersion,
    required this.backendVersion,
    required this.onDismiss,
  });

  final String appVersion;
  final String backendVersion;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.errorContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Icon(
                Icons.warning_amber_outlined,
                color: colorScheme.onErrorContainer,
                size: 20,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'versionMismatch.message'.tr(args: [
                    appVersion,
                    backendVersion,
                  ]),
                  style: TextStyle(
                    color: colorScheme.onErrorContainer,
                    fontSize: 13,
                  ),
                ),
              ),
              IconButton(
                onPressed: onDismiss,
                tooltip: 'common.close'.tr(),
                icon: Icon(
                  Icons.close,
                  color: colorScheme.onErrorContainer,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
