import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/message.dart';
import '../../../../resources/constants.dart';
import '../../../../utils/timezone_iso.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../../core/auth_cubit.dart';
import '../../cubits/messages/messages_cubit.dart';

/// The message list (unread, the desktop channel).
class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final MessagesCubit _cubit = Modular.get<MessagesCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'messages.title'.tr(),
        child: BlocBuilder<MessagesCubit, MessagesState>(
          bloc: _cubit,
          builder: (context, state) => switch (state) {
            MessagesLoading() => const Center(
                child: CircularProgressIndicator(),
              ),
            MessagesFailed(:final message) => AppMessage(
                icon: Icons.error_outline,
                title: 'common.unknownError'.tr(),
                subtitle: message,
                actionLabel: 'common.retry'.tr(),
                onAction: _cubit.load,
              ),
            MessagesReady(:final messages) => messages.isEmpty
                ? AppMessage(
                    icon: Icons.notifications_none,
                    title: 'messages.empty'.tr(),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    itemCount: messages.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) =>
                        _MessageCard(messages[index]),
                  ),
          },
        ),
      );
}

/// A single message card. The look depends on the message type.
class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message);

  final Message message;

  /// Marks as read and shows a confirmation. The list updates itself: the
  /// cubit drops the read message from the items.
  Future<void> _markRead(BuildContext context) async {
    final ok = await Modular.get<MessagesCubit>().markRead(message.id);
    if (!context.mounted) return;
    if (ok) {
      AppNotice.success('messages.read'.tr());
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }

  /// Dialog with an answer to the habit-accomplish request.
  ///
  /// On top the time picker (prefilled with the user's current time), below
  /// the options: "done" / "failed" / "skip" send a report
  /// (`POST /api/message/<id>/habit-accomplish/`) with the `report_date` date,
  /// the picked time and the matching status; "read" only marks the message
  /// as read (`POST /api/message/<id>/read/`).
  Future<void> _askAccomplish(BuildContext context) async {
    final result = await showDialog<_HabitAccomplishResult>(
      context: context,
      builder: (context) => const _HabitAccomplishDialog(),
    );
    if (result == null || !context.mounted) return;

    final cubit = Modular.get<MessagesCubit>();
    final auth = Modular.get<AuthCubit>();

    // "Read" — simply mark the message as read.
    if (result.answer == _HabitAnswer.read) {
      final ok = await cubit.markRead(message.id);
      if (!context.mounted) return;
      if (ok) {
        AppNotice.success('messages.read'.tr());
      } else {
        AppNotice.error('common.unknownError'.tr());
      }
      return;
    }

    // The rest is a habit report. The date comes from `report_date`, the time
    // is the user's pick, in the profile timezone.
    final status = result.answer.status;
    if (status == null) return;
    if (auth.state.user == null) await auth.loadProfile();
    final timezone = auth.state.user?.timezone;
    final date = _reportDateWithTime(message.reportDate, result.time, timezone);

    final ok = await cubit.accomplish(
      id: message.id,
      date: date,
      status: status,
    );
    if (!context.mounted) return;
    if (ok) {
      AppNotice.success('habits.reportSent'.tr());
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }

  /// Sends the answer to the question [question] (`notification_question`).
  ///
  /// `POST /api/message/answer/` goes out with the message `id` and `answer` —
  /// the title of the chosen button; the server runs the button's `action`.
  Future<void> _answer(BuildContext context, MessageQuestion question) async {
    final ok = await Modular.get<MessagesCubit>().answer(
      id: message.id,
      answer: question.title,
    );
    if (!context.mounted) return;
    if (ok) {
      AppNotice.success('messages.answerSent'.tr());
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }

  /// Builds an ISO string with an offset: the [reportDate] date
  /// (`yyyy-MM-dd`) plus the [time] time, in the [timezone]. An invalid date
  /// means today.
  String _reportDateWithTime(
    String? reportDate,
    TimeOfDay time,
    String? timezone,
  ) {
    final parsed = DateTime.tryParse(reportDate ?? '') ?? DateTime.now();
    final local = DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      time.hour,
      time.minute,
    );
    return toIsoWithTimezone(local, timezone);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // The look depends on the message type.
    switch (message.notificationType) {
      case Message.typeNotificationMessage:
        final text = message.title;
        if (text.isEmpty) return const SizedBox.shrink();
        return Container(
          key: ValueKey(message.id),
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(text, style: theme.textTheme.bodyMedium),
              ),
              IconButton(
                icon: const Icon(Icons.done_outline),
                tooltip: 'messages.markRead'.tr(),
                onPressed: () => _markRead(context),
              ),
            ],
          ),
        );

      case Message.typeNotificationQuestion:
        // A question with buttons: a title plus one button per option. The
        // buttons stack vertically and stretch across the card width.
        return Container(
          key: ValueKey(message.id),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.help_outline,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      message.title.isEmpty
                          ? 'messages.fallbackQuestion'.tr()
                          : message.title,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  // No answer given — it can simply be marked as read.
                  IconButton(
                    icon: const Icon(Icons.done_outline),
                    tooltip: 'messages.markRead'.tr(),
                    onPressed: () => _markRead(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final question in message.questions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _answer(context, question),
                      child: Text(question.title),
                    ),
                  ),
                ),
            ],
          ),
        );

      case Message.typeHabitAskAccomplish:
        final text = message.title.isEmpty
            ? 'messages.fallbackHabitQuestion'.tr()
            : message.title;
        return Container(
          key: ValueKey(message.id),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(cardRadius),
            onTap: () => _askAccomplish(context),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.help_outline,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(text, style: theme.textTheme.bodyMedium),
                  ),
                ],
              ),
            ),
          ),
    );

      default:
        // Unknown type: the server sent something the client cannot render
        // yet. It is not hidden — a button shows the raw JSON, so it is clear
        // what exactly arrived.
        return Container(
          key: ValueKey(message.id),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(cardRadius),
          ),
          child: Row(
            children: [
              Icon(
                Icons.help_outline,
                color: theme.colorScheme.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => _showRawJson(context, message),
                    child: Text(
                      'messages.unknownType'.tr(),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }

  /// A dialog with the message's original JSON — for unknown types.
  Future<void> _showRawJson(BuildContext context, Message message) {
    final json = const JsonEncoder.withIndent('  ')
        .convert(message.raw);
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('messages.unknownType'.tr()),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: SelectableText(
              json,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('common.close'.tr()),
          ),
        ],
      ),
    );
  }
}

/// The answer dialog result: the chosen option and the picked time.
class _HabitAccomplishResult {
  const _HabitAccomplishResult(this.answer, this.time);

  final _HabitAnswer answer;
  final TimeOfDay time;
}

/// The dialog answering a habit-accomplish request.
///
/// The first field is the time (prefilled with now). Below are four options.
/// A choice returns [_HabitAccomplishResult]; cancelling returns `null`.
class _HabitAccomplishDialog extends StatefulWidget {
  const _HabitAccomplishDialog();

  @override
  State<_HabitAccomplishDialog> createState() => _HabitAccomplishDialogState();
}

class _HabitAccomplishDialogState extends State<_HabitAccomplishDialog> {
  /// The prefilled time — the user's current (local) time.
  TimeOfDay _time = TimeOfDay.now();

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null && mounted) setState(() => _time = picked);
  }

  /// `HH:mm` as shown in the field.
  String get _timeText {
    final hh = _time.hour.toString().padLeft(2, '0');
    final mm = _time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // The time field comes first. A tap opens the time picker.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: InkWell(
                onTap: _pickTime,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'common.time'.tr(),
                    suffixIcon: const Icon(Icons.access_time),
                  ),
                  child: Text(_timeText),
                ),
              ),
            ),
            const Divider(height: 1),
            for (final answer in _HabitAnswer.values)
              ListTile(
                leading: Icon(answer.icon, color: answer.color(theme)),
                title: Text(answer.labelKey.tr()),
                onTap: () => Navigator.of(context).pop(
                  _HabitAccomplishResult(answer, _time),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('common.cancel'.tr()),
        ),
      ],
    );
  }
}

/// Answer options for a habit-accomplish request.
///
/// [status] is the status for `habit-accomplish` (`completed` / `failed` /
/// `skipped`). For "read" the status is `null`: the message is only marked as
/// read (`POST …/read/`). [labelKey] is the translation key of the button
/// text.
enum _HabitAnswer {
  completed('messages.completed', Icons.check_circle_outline, 'completed'),
  failed('messages.failed', Icons.cancel_outlined, 'failed'),
  skipped('messages.skipped', Icons.skip_next_outlined, 'skipped'),
  read('messages.markRead', Icons.done_outline, null);

  const _HabitAnswer(this.labelKey, this.icon, this.status);

  /// The translation key of the button text.
  final String labelKey;
  final IconData icon;

  /// The report status for the server; `null` means "read" (mark only).
  final String? status;

  /// The icon colour: "failed" is red, the rest follow the theme.
  Color color(ThemeData theme) => switch (this) {
        _HabitAnswer.failed => theme.colorScheme.error,
        _ => theme.colorScheme.primary,
      };
}
