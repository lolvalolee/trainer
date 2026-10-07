import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../domain/models/message.dart';
import '../../../../resources/constants.dart';
import '../../../../widgets/app_core/app_message.dart';
import '../../../../widgets/app_core/app_notice.dart';
import '../../../../widgets/app_core/app_page.dart';
import '../../cubits/messages/messages_cubit.dart';

/// Список повідомлень (непрочитані, десктопний канал).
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

/// Картка одного повідомлення. Вигляд залежить від типу повідомлення.
class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message);

  final Message message;

  /// Позначає прочитаним і показує підтвердження. Список сам оновиться:
  /// кубіт прибирає прочитане з-поміж елементів.
  Future<void> _markRead(BuildContext context) async {
    final ok = await Modular.get<MessagesCubit>().markRead(message.id);
    if (!context.mounted) return;
    if (ok) {
      AppNotice.success('messages.read'.tr());
    } else {
      AppNotice.error('common.unknownError'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Поки підтримуємо лише `notification_message`: показуємо `extra_data.title`
    // і кнопку «прочитано». Інші типи лишаються без вигляду (розширимо).
    final String? text = switch (message.notificationType) {
      Message.typeNotificationMessage => message.title,
      _ => null,
    };
    if (text == null || text.isEmpty) return const SizedBox.shrink();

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
  }
}
