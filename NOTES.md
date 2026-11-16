# TODO / заметки по проекту

Живой список того, к чему надо вернуться. Правила поведения — в `AGENTS.md`,
здесь только «что осталось» и «что заметили».

---

## 1. Перевести остальные формы на `EncryptedTextField` (сделано)

Сделано (новый виджет `lib/widgets/app_core/encrypted_text_field.dart`):
- [x] форма **события** — `calendar_module/screens/event_form/event_form_screen.dart`
- [x] форма **регулярной події** — `regular_events_module/screens/regular_event_create/regular_event_form_screen.dart`
- [x] форма **привычки** — `habits_module/screens/habit_create/habit_form_screen.dart`
- [x] форма **вправы** — `exercises_module/screens/exercises/exercise_form_screen.dart`
- [x] форма **тренировки** — `training_module/screens/training_create/training_create_screen.dart`
- [x] форма **произвольной форми** — `custom_form_module/screens/custom_form_create/custom_form_create_screen.dart`
- [x] форма **заметки** — `notes_module/screens/note_create/note_create_screen.dart`

Копипаста (`_selectedKeys` + `TextField` + `_encrypt` + `DecryptKeyDialog`)
ушла из всех форм. Осталась только в форме **ключа** — там шифруется
`check_phrase` самого ключа, это другая задача, не шифрованое поле записи.

Что добавилось в `EncryptedTextField` по ходу:
- `maxLines`/`minLines`/`border`/`alignLabelWithHint` — многострочная заметка;
- `prefill` ([`EncryptedFieldPrefill`]) — программная подстановка текста и
  ключей; нужна тренировке, которая копирует название регулярной події.

**Важно про `PUT`:** вправа обновляется через `PUT` (полная замена), а не
`PATCH`. Поэтому правило «поле не трогали → не отправляем» там звучит как
«поле не трогали → отправляем **прежнее**»: `name` = `initialValue.toJson()`.
Иначе сервер обнулил бы имя. Для этого в библиотеке
`Exercise.update_exercise()` получил `clear_name` и `current`.

---

## 2. Дифф (`PATCH`) в остальных ресурсах — ОТЛОЖЕНО

**Статус: не трогаем.** Вопрос упирается в бэкенд, а не во фронт.

Правило из `AGENTS.md` («`PATCH` — это диф, не тронутое поле в тело не
входит») сейчас выполнено **только** у регулярных событий
(`RegularEventApi.updateEvent`). Остальные модули обновляются через **`PUT`**
— полная замена. Там «не трогали → не отправляем» невозможно: `PUT` без
поля обнулит его. В форме вправы по этой причине сделано вынужденное
исключение: «не трогали» → отправляем прежнее значение.

Ресурсы с `PUT`, которые надо пересмотреть:
- [ ] `user-exercise` (`user_exercise_api.dart`) — вправа (обход уже стоит)
- [ ] `user-habit` — привычка
- [ ] `note` — заметка
- [ ] `custom-form` — произвольная форма
- [ ] `user-training` — тренировка
- [ ] `encryption-key` — ключи шифрования

**Развилка, без которой начинать нельзя:** принимает ли бэкенд `PATCH` на
этих эндпоинтах. Если да — переводим и правило начинает работать буквально.
Если нет — остаётся `PUT`, и тогда «диф» касается только интерфейса
(что считать изменённым), а не тела запроса. Никаких правок, пока нет
ответа по бэкенду.

Мелочи из этого же пункта (тоже отложены):
- [ ] `regular_event_api.dart` — `tags` и `public` уходят всегда; по
  договорённости слать только изменившиеся.
- [ ] `private_settings_api.dart` — `POST` вместо `PATCH`: проверить, что
  бэкенд действительно ждёт `POST`.
- [ ] Форма события: `extra_data` всегда уходит целиком — при **создании**
  пустой объект тоже не стоит слать.

---

## 3. Замеченные проблемы

- [ ] **Копипаста в слое `api/` и `repository/` — вынести в общие места.**
  Замер по `lib/`:
  - `String _messageFor(DioException e)` — **18 копий** (все `data/services/*_api.dart`);
  - тексты ошибок поверх него (`Не вдалося зʼєднатися з сервером`,
    `Сервер не відповідає. Перевірте зʼєднання`, `Не вдалося завантажити …`)
    — **17 копий**;
  - `Немає токена доступу — спершу потрібен вхід` — **17 копий**
    (все `data/repositories/*_repository.dart`, геттер `_token`);
  - конструктор `Dio + baseUrl` — ~18 копий.

  Сделано:
  - [x] `data/services/api_error.dart` — одна `apiErrorMessage(e, what: ...)`
    вместо 18 копий `_messageFor`; `what` — фраза конкретного api.
    Заодно унифицировано `з сервером` → `із сервером`.
  - [x] `AuthRepository.tokenOrThrow` — вместо 17 геттеров `_token`
    (и двух блоков внутри `auth_repository.dart`).

  - [x] `data/services/base_api.dart` — `BaseApi` с `Dio`/`baseUrl`/
    `defaultBaseUrl`/`url(path)`; все 18 api наследуют его и объявляют только
    `_path` и методы (`UserStatusApi({super.dio, super.baseUrl})`).
    Заодно собраны URL: `'$_baseUrl$_path$id/'` → `'${url(_path)}$id/'`.

  - [x] Тексты ошибок в экранах: кубиты `scripts`, `api_keys`, `conditions`,
    `user_status` теперь хранят `error` в `*Ready`-состоянии + `takeError()`
    (забрать один раз). Экраны показывают **текст с сервера**, своих фраз
    не придумывают: `AppMessage(title: 'Помилка', subtitle: message)`.
    `apiErrorMessage` при наличии `response` без `detail` отдаёт
    `Сервер повернув помилку (<code>)` — не врём своей фразой.

  Осталось:
  - [x] **Формы, чьи кубиты теряли список на ошибке.** Вместо `emit(*Failed)`
    кубиты теперь помнят текст ошибки и отдают его через `takeError()`, а
    список остаётся на месте: `regular_event_detail` (`takeConditionError`),
    `private_settings` (`takeSaveError`). `script_create_screen` уже работал
    так.
  - [x] **Свои фразы в экранах убраны:**
    - `regular_event_condition_form` — «Не вдалося створити умову» →
      текст кубита;
    - `regular_events_screen` и `point_type_screen` — «Не вдалося визначити
      тип…» → `assignByName` теперь кидает `StateError` с причиной, экран
      её показывает;
    - `profile_edit_screen` (приватні налаштування) — «Не вдалося зберегти»
      → `takeSaveError()`;
    - `dashboard_screen` — там уже показывается `message` с сервера.

- [x] ~~**Общие каркасы экранов повторяются.** Модалка с `ListTile`-кнопками~~
  — **модалка вынесена**: `widgets/app_core/actions_dialog.dart`.
  `DialogAction` (подпись, иконка, красное, `value`) + `showActionsDialog`.
  Расширение без правки окна: необязательный `builder` (свой вид пункта) и
  необязательный `onTap` (обработать внутри, для пунктов, одинаковых во всех
  экранах). Нажатие по умолчанию — через `value` и `switch` в экране.
  Переведены 10 окон: `api_keys`, `conditions`, `scripts`, `user_status`,
  `point_type`, `reward`, `reward_view`, `regular_events`, `dashboard`,
  `trainings_list`. Не тронуто: `messages_screen` — там не меню, а ввод
  времени.
- [x] ~~**Каркас формы** «поле + `_busy` + `FilledButton` со спиннером»~~ —
  **кнопка вынесена**: `widgets/app_core/submit_button.dart` (`label`,
  `saving`, `onPressed`). Переведено 17 экранов. `_saving` и логика
  сохранения остались в формах — кнопка только рисует.

- [ ] **`KeysMultiSelect` / `load()`** — см. §3: три вызова, решить про
  загрузку на старте.
- [x] ~~**Формы без `EncryptedTextField`** (см. п.1) **не защищены** от
  перезаписи `«not decrypted»`~~ — **закрыто**: все формы переведены, правило
  живёт в одном виджете.
- [ ] **`_keyVault.all`** отдаёт копию карты при каждом вызове. В горячих
  местах (списки) брать `passwordFor` точечно.
- [x] ~~**`KeysMultiSelect` / `load()` вызывается в нескольких местах**~~ —
  после перевода форм осталось три вызова: `EncryptedTextField` (сам виджет
  обязан быть самодостаточным) и две формы, где своё шифрование
  (`point_type_form_screen`, `reward_form_screen`). Это место для загрузки
  ключей на старте — см. §7, если решим переезжать.
- [ ] **`RegularEventFormScreen`**: при создании пустое имя → `AppNotice` и
  выход; при редактировании — `"name": null` (решает сервер). Разное
  поведение осознанно, но стоит перепроверить на реальном ответе сервера.
- [ ] **`LocalizedValue.deciphered`**: неудачную расшифровку не кешируем
  (правильно), но нет способа форсированно перечитать после ввода пароля —
  сейчас пересчёт идёт за счёт повторного вызова в `EncryptedTextField`.
  Проверить, что кеш не держит устаревшее значение после смены ключей.

---

## 3a. Унификация форм — ОТЛОЖЕНО

Не трогаем, пока не решили отдельно.

Уже вынесено над формами: шифроване поле (`EncryptedTextField`),
кнопка сохранения (`SubmitButton`), меню действий (`actions_dialog`).
Выше этого уровня 17 форм всё ещё собираются вручную.

Что там повторяется: каркас «`AppPage` + скролл + поля + `SubmitButton` внизу»,
`bool _saving`, `setState(() => _saving = true/false)` вокруг `await`, показ
ошибки (`AppNotice` или `takeError()`), закрытие экрана (`Navigator.pop`)
или переход назад после успеха.

Развилка, с которой начинать: делать общий виджет-обёртку формы (заберёт
вёрстку и `_saving`, но навяжет один способ показа ошибок и навигации)
или оставить формы как есть и выносить только куски по мере появления
третьей копии. Сначала — решить это, потом код.

---

## 4. Отложенные решения (из разбора проблем шифрования)

- [ ] **4C.** Пароли ключей — `sessionStorage` на web, чтобы `Ctrl+F5` не
  стирал введённые пароли (сейчас только память, осознанно).
- [ ] **4D.** Мастер-пароль + зашифрованное хранилище паролей на диске.
- [ ] **`extra_data` не шифруем** — отложено; соглашение «секретов не храним».
  Пересмотреть, если появятся сценарии с персональными данными.

---

## 5. Ошибка токена → экран «сессия истекла» (сделано) и хвосты

Сделано: отдельный экран `login_module/screens/session_expired/`,
маршрут `SessionExpiredRoute`, переход в `App._leaveToLoginOnSignOut`.

- [x] Срабатывание **только на 401**. Точка расширения — одна константа
  `AuthGuard.expiredCodes` (`data/services/auth_guard.dart`). Чтобы добавить
  403 — вписать его в это множество, больше нигде править не нужно
  (перехватчик спрашивает `AuthGuard.isExpired`).
- [x] Признак «сессию снял сервер» (`AuthRepository.sessionExpired`) —
  отличает отказ по токену от ручного выхода. Выход сам → форма входа,
  отказ по токену → экран «сессия истекла».

### Замеченные косяки (не правились, чтобы не раздувать задачу)

- [x] **`AuthProblemMessage` удалён.** Это был старый механизм «покажем
  сообщение с кнопкой входа», нужный до появления глобального перехода. При
  401 он больше не срабатывает (`App` уводит на `SessionExpiredScreen`
  раньше), а на 403 кнопка входа вводила в заблуждение. Экран награды
  показывает обычное `AppMessage` с «Повторити».
- [x] ~~**Гонка на старте в `AuthRepository`**~~ — **проверено, неактуальна.**
  Гипотеза была: 401 придёт раньше `load()` и `signOut()` сотрёт валидные
  токены. Проверка по коду: до `load()` уходит ровно **один** запрос —
  `GET /api/version/`, он не требует токена и уже выведен из-под стража
  (`BaseApi.withNoAuthGuard`). Всё остальное стартует только после чтения
  токенов и только при живой сессии:
  - `GET /api/profile/` — `SplashCubit._loadProfile()` (после `Future.wait`
    с `_auth.load()`) и `UserSocketCubit._onAuth()` (только `isLoggedIn`);
  - `GET /api/content-types/` — `SplashCubit._loadContentTypes()`, то же
    условие;
  - `WS /ws/user/<id>/` — только при наличии `user.id`.
  Флаг `_loaded` в `AuthRepository` не нужен: лечил бы то, чего не бывает.
- [x] **Перехватчик реагировал только на `onResponse` — отказ по токену не
  ловился вообще.** Проверено по исходникам `dio` 5.11.1
  (`dio_mixin.dart`, `_dispatchRequest`): при дефолтном `validateStatus`
  401 превращается в `DioException.badResponse` и идёт по цепочке `onError`,
  а `onResponse` вызывается только для 2xx. Исправлено: проверка стоит в
  обоих обработчиках. Тест `test/auth_guard_test.dart` фиксирует поведение
  (401 → сигнал, 403/500/200 → нет) и **падает**, если ветку `onError`
  убрать.
- [x] **`AuthGuard` докстринг поправлен** — описан реальный слушатель
  (`AuthRepository`) и цепочка до `App`.
- [x] **Один источник «где мы»** — `currentRoutePath()` в
  `utils/navigate_mixin.dart`. Его используют и `NavigateMixin`, и `App`.
  Покрыто тестом `test/navigate_current_path_test.dart` (после старта путь
  равен `/loginModule/login`).

---

## 6. Зависимости: сделано и что осталось

Обновлено и проверено (analyze + тесты после каждого):
- [x] `pointycastle` 3.9.1 → 4.0.0 (шифрование `CryptoJsAes`, тесты зелёные)
- [x] `equatable` 2.1.0 → 3.0.0
- [x] `flutter_bloc` 8.1.6 → 9.1.1 (+ `bloc` 9.2.1)
- [x] `flutter_lints` 4.0.0 → 6.0.0 (+ `lints` 6.1.0)

- [ ] **`flutter_modular` 6.4.1 → 7.1.1 — отложено осознанно.**
  Это **не обновление, а полный рерайт пакета** (CHANGELOG 7.0.0-dev.1:
  «Ground-up rewrite»). Что меняется:
  - глобальный `Modular` (facade) удалён → `context.pushNamed`/`navigate`/`pop`;
  - `Module` с `List<Bind> get binds` / `List<ModularRoute> get routes`
    заменён на `createModule(register:)` + `ModularContext`;
  - `ModuleRoute`/`ChildRoute`/`Bind` → `route(path, child:, provide:, children:)`;
  - `modular_core` и `result_dart` уходят из зависимостей;
  - `TransitionType.rightToLeft`/`fadeIn` больше нет (остались
    `material`/`fade`/`none`), нужен `CustomTransition`;
  - `binds` → `register`; DI — `auto_injector` под капотом.

  Замер по нашему коду на момент откладывания: **229 ошибок компиляции**,
  189 из них — `undefined_identifier` (`Modular`), 21 — модули без
  `register`, 19 — удалённые `TransitionType`.

  Это отдельная задача на день-два, а не пункт «обновить пакеты»: трогает
  **все** модули, роутинг, кубиты и DI. Начинать её стоит отдельно, с
  планом и без смешивания с другими правками.

- [ ] **Заблокированы ограничениями (руками не поднять):**
  `material_color_utilities` 0.13.0 (0.13.1) и `test_api` 0.7.12 (0.7.15) —
  транзитивные, ждут обновления родителей. После `flutter_modular` 7
  пересмотреть.
