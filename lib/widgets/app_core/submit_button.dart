import 'package:flutter/material.dart';

/// Главная кнопка формы: «Сохранить», «Добавить», «Создать».
///
/// Пока [saving] — кнопка заблокирована и показывает спиннер вместо подписи.
/// Если [onPressed] `null` (форма не готова к сохранению), кнопка тоже
/// неактивна.
///
/// Только отрисовка: чем именно является «сохранение», решает форма.
class SubmitButton extends StatelessWidget {
  const SubmitButton({
    super.key,
    required this.label,
    required this.saving,
    required this.onPressed,
  });

  /// Текст кнопки (`'common.save'.tr()` и подобные).
  final String label;

  /// Идёт сохранение — спиннер и блокировка.
  final bool saving;

  /// Что сделать по нажатию; `null` — кнопка неактивна.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          // Пока идёт сохранение, повторное нажатие невозможно — отсюда же
          // защита от двойной отправки.
          onPressed: saving ? null : onPressed,
          child: saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(label),
        ),
      );
}
