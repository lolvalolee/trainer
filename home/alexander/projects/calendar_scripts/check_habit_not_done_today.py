"""Привычка не выполнена сегодня — отправь сообщение в телеграм и на десктоп.

Параметры скрипта (``handler_extra_data``):

- ``habit`` — имя привычки (обязательно);
- ``message`` — текст сообщения, который нужно отправить (обязательно).

Логика: находим привычку по имени, смотрим, сколько она выполнена сегодня
(``count_today``). Если ни разу (меньше 1) — отправляем ``message`` двумя
транспортами: ``telegram`` и ``desktop``.
"""
import sys

from calendar_scripts import get_handler_extra_data
from calendar_scripts.models import Habit, Message, NotificationTransport

sys.path.append('./')


def handle():
    params = get_handler_extra_data()

    habit_name = params.get('habit')
    message = params.get('message')

    if not habit_name or not message:
        print('check_habit_not_done_today: нужны параметры habit и message')
        return

    # Имя — зашифрованное поле, поиск по серверу его не найдёт,
    # поэтому фильтруем на клиенте.
    matches = [h for h in Habit.objects() if h.name.value == habit_name]
    if not matches:
        print(f'check_habit_not_done_today: привычка не найдена: {habit_name}')
        return

    habit = matches[0]

    if habit.count_today >= 1:
        return

    Message.simple_message(
        message,
        NotificationTransport.telegram(),
        NotificationTransport.desktop(),
    )
