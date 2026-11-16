import 'package:flutter/material.dart';

/// Один пункт меню действий — то, что экран передаёт в [showActionsDialog].
///
/// Пункт — это **данные**, он не знает, как его рисуют: обычный пункт рисует
/// само окно, необычный — через необязательный [builder].
class DialogAction<T> {
  const DialogAction({
    required this.label,
    required this.icon,
    this.destructive = false,
    this.value,
    this.onTap,
    this.builder,
  });

  /// Подпись пункта.
  final String label;

  /// Иконка слева.
  final IconData icon;

  /// Красный пункт (удаление и прочие необратимые действия).
  final bool destructive;

  /// Что вернуть из окна. Экран сравнивает его со своим `enum` — так новый
  /// пункт добавляется без правки окна.
  final T? value;

  /// Обработать **внутри** окна. Для пунктов, одинаковых во многих экранах
  /// (напр. «Копировать ID»): функция лежит в одном месте.
  ///
  /// Если задан — [value] не возвращается: окно закрывается, вызывая [onTap].
  final VoidCallback? onTap;

  /// Нарисовать пункт по-своему. `null` — стандартный `ListTile`.
  ///
  /// Нужно для вида, который не выражается полями (`SwitchListTile`,
  /// подпись под названием). Виджет, отданный экраном в одном месте, потом
  /// переиспользуется из хелпера — не копией в каждом экране.
  final Widget Function(BuildContext context, DialogAction<T> action)? builder;
}

/// Универсальное меню действий: заголовок + список пунктов.
///
/// Возвращает [DialogAction.value] выбранного пункта или `null`, если окно
/// закрыли. `null` **не** возвращается, если у пункта был задан
/// [DialogAction.onTap]: такой пункт закрывает окно сам и ничего не отдаёт.
///
/// Окно не содержит бизнес-логики: что делать с выбором, решает экран.
Future<T?> showActionsDialog<T>(
  BuildContext context, {
  required List<DialogAction<T>> actions,
  String? title,
}) {
  return showDialog<T>(
    context: context,
    builder: (context) => AlertDialog(
      title: title == null
          ? null
          : Text(title, style: Theme.of(context).textTheme.titleMedium),
      contentPadding: const EdgeInsets.symmetric(vertical: 8),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final action in actions) _buildAction(context, action),
        ],
      ),
    ),
  );
}

/// Рисует один пункт: если экран задал [DialogAction.builder] — его, иначе
/// стандартный `ListTile`.
///
/// Решение принимается здесь, в одном месте: экран только заполняет пункт.
Widget _buildAction<T>(BuildContext context, DialogAction<T> action) {
  final custom = action.builder;
  if (custom != null) return custom(context, action);

  final theme = Theme.of(context);
  final color = action.destructive ? theme.colorScheme.error : null;

  return ListTile(
    leading: Icon(action.icon, color: color),
    title: Text(action.label, style: TextStyle(color: color)),
    onTap: () => _onTap<T>(context, action),
  );
}

/// Закрывает окно: пункт с [DialogAction.onTap] сначала выполняет его.
void _onTap<T>(BuildContext context, DialogAction<T> action) {
  Navigator.of(context).pop(action.onTap == null ? action.value : null);
  action.onTap?.call();
}
