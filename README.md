# Flutter Starter

Робочий каркас Flutter-застосунку і водночас навчальний текст: як створити
проєкт, як влаштовані пакети, і як розкласти код так, щоб через пів року в
ньому можна було щось знайти.

Демо всередині — список справ: заставка, список, екран однієї справи,
налаштування з темою й мовою. Мало функцій навмисно: важлива не сама справа,
а те, як шматки складені між собою.

```bash
flutter pub get
flutter run          # на підключеному пристрої чи емуляторі
flutter test         # 11 тестів, мають пройти всі
flutter analyze      # має бути "No issues found!"
```

---

## Зміст

1. [Flutter за п'ять хвилин](#1-flutter-за-пять-хвилин)
2. [Як створити проєкт](#2-як-створити-проєкт)
3. [Анатомія проєкту](#3-анатомія-проєкту)
4. [pubspec.yaml і пакети](#4-pubspecyaml-і-пакети)
5. [Пакети цього стартера](#5-пакети-цього-стартера)
6. [Віджети](#6-віджети)
7. [Стан: від setState до Cubit](#7-стан-від-setstate-до-cubit)
8. [Архітектура](#8-архітектура)
9. [Як додати нову фічу](#9-як-додати-нову-фічу)
10. [Тести](#10-тести)
11. [Команди на щодень](#11-команди-на-щодень)
12. [Типові граблі](#12-типові-граблі)

---

## 1. Flutter за п'ять хвилин

Flutter — це не обгортка над нативними контролами. Він малює **кожен піксель
сам**, власним рушієм, на свій `Canvas`. Тому кнопка виглядає однаково на
Android, iOS і в браузері, і тому ж вигляд не «поїде» після оновлення ОС.

Мова — **Dart**: типізована, з `null safety`, синтаксис зрозумілий будь-кому
після Java/Kotlin/TypeScript/Swift. Компілюється AOT у машинний код для
релізу і JIT у debug — звідси **hot reload**: змінюєш код, тиснеш `r`, стан
застосунку лишається на місці.

Якщо порівнювати зі знайомим:

| Знайоме | У Flutter |
|---|---|
| React-компонент | `Widget` |
| `render()` | `build(BuildContext)` |
| props | поля `final` у конструкторі віджета |
| CSS | параметри віджетів + `ThemeData` |
| `useState` | `setState` або Cubit/Bloc |
| npm + package.json | pub + `pubspec.yaml` |
| npm run build | `flutter build apk` / `ipa` |

Головна відмінність від вебу: **немає CSS і немає окремої розмітки**. UI — це
дерево об'єктів Dart. Відступ — це віджет (`Padding`). Центрування — віджет
(`Center`). Спершу дратує, потім виявляється, що все в одному місці й одною
мовою.

---

## 2. Як створити проєкт

### Встановлення SDK

Найпростіше — через **fvm** (Flutter Version Management): він тримає окремі
версії SDK під різні проєкти, і оновлення в одному не ламає інший.

```bash
brew tap leoafarias/fvm && brew install fvm
fvm install stable
fvm global stable

flutter doctor        # покаже, чого бракує: Xcode, Android SDK, ліцензії
flutter doctor --android-licenses
```

`flutter doctor` треба довести до зелених галочок хоча б для тієї платформи,
під яку збираєшся. Червоний хрестик на `Chrome` не заважає збирати під Android.

### Створення

```bash
flutter create --org com.yourcompany --project-name my_app --platforms=android,ios my_app
```

- `--org` — обернений домен. З нього збереться `applicationId` для Android і
  `bundleId` для iOS. **Змінити потім боляче** (треба правити Gradle, Xcode,
  Firebase, підписи), тому подумай зараз.
- `--project-name` — має бути валідним іменем Dart-пакета:
  `snake_case`, без дефісів і великих літер.
- `--platforms` — перелічуй тільки те, що реально потрібно. Зайві теки
  `web/`, `windows/`, `linux/`, `macos/` = зайвий шум і зайві помилки збірки.
  Додати платформу пізніше — одна команда: `flutter create --platforms=web .`

### Запуск

```bash
flutter devices                 # що доступне
flutter run                     # debug на першому пристрої
flutter run -d chrome           # конкретний пристрій
flutter run --release           # без debug-оверхеду, повільніша збірка
```

У запущеному `flutter run`: `r` — hot reload, `R` — hot restart (стан
скидається), `q` — вихід. Hot reload не підхоплює зміни в `main()`, у полях
рівня класу і в `initState` — там потрібен `R`.

---

## 3. Анатомія проєкту

```
my_app/
├── lib/                  ← увесь Dart-код. 99% часу проводиться тут
│   └── main.dart         ← точка входу, функція main()
├── test/                 ← юніт- і віджет-тести
├── assets/               ← картинки, шрифти, json (треба оголосити в pubspec!)
├── android/              ← нативний Android-проєкт (Gradle, маніфест, іконки)
├── ios/                  ← нативний iOS-проєкт (Xcode, Info.plist, іконки)
├── pubspec.yaml          ← залежності, версія, ассети, шрифти
├── pubspec.lock          ← точні версії, які реально стоять. У git — так
├── analysis_options.yaml ← правила лінтера
└── .gitignore
```

Що важливо знати з першого дня:

- **`android/` та `ios/` — не згенеровані «на льоту»**. Це справжні проєкти,
  які треба комітити. Туди йдуть дозволи (камера, геолокація), іконки,
  ключі підпису, налаштування Firebase.
- **`build/` не комітиться** — це артефакти збірки.
- **`pubspec.lock` комітиться** для застосунків (щоб у всіх однакові версії) і
  **не комітиться** для бібліотек.
- Ассети не підхоплюються самі: файл у `assets/` не існує для застосунку,
  поки він не перелічений у `pubspec.yaml`.

---

## 4. pubspec.yaml і пакети

`pubspec.yaml` — це `package.json` світу Dart: назва, версія, залежності,
ассети, шрифти.

```yaml
name: flutter_starter          # ім'я пакета, воно ж у import 'package:flutter_starter/...'
version: 1.0.0+1               # 1.0.0 = версія для сторів, +1 = build number
                               # build number треба піднімати на КОЖЕН заліт у сторі

environment:
  sdk: ">=3.6.0 <4.0.0"        # яка версія Dart потрібна

dependencies:                  # їде в реліз
  flutter:
    sdk: flutter
  flutter_bloc: ^8.1.6

dev_dependencies:              # тільки для розробки: тести, лінтери, генератори
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/translations/     # тека зі слешем = всі файли в ній (без вкладених!)
    - assets/images/logo.png   # або конкретний файл
```

### Як читати версії

`^8.1.6` означає «від 8.1.6 включно до 9.0.0». Тобто дозволені виправлення й
нові фічі, але не ламкі зміни. Це майже завжди те, чого ти хочеш.

- `8.1.6` — рівно ця версія. Тільки коли щось справді горить.
- `>=8.0.0 <9.0.0` — те саме, що `^8.0.0`, довшим способом.
- `any` — не роби так.

`pubspec.lock` фіксує, що реально стоїть. `pubspec.yaml` каже «яка завгодно
8.x», а lock каже «саме 8.1.6, і в колеги теж буде 8.1.6».

### Команди

```bash
flutter pub add dio                 # додати (сам впише правильний ^-діапазон)
flutter pub add --dev mocktail      # у dev_dependencies
flutter pub get                     # доставити за pubspec/lock
flutter pub upgrade                 # підняти в межах ^ і переписати lock
flutter pub outdated                # що застаріло і наскільки болісно оновлювати
flutter pub remove dio
```

### Як обирати пакет

pub.dev показує три відсотки: **likes**, **pub points** (автоматична оцінка
якості: документація, тести, підтримка платформ) і **downloads**. Дивись на
них, але передусім — на:

1. **Дату останнього релізу.** Пакет без оновлень 2+ роки на новій версії
   Flutter зазвичай уже не збирається.
2. **Кількість відкритих issues і чи відповідає автор.**
3. **Чи це «Dart-only» пакет, чи плагін із нативним кодом.** Плагін (камера,
   Bluetooth, покупки) тягне за собою нативну частину — це і ризик збірки, і
   робота під кожну платформу окремо.
4. **Чи не пишеться це за 30 рядків самому.** Половина дрібних пакетів —
   одна функція, яку простіше мати у себе в `utils/`, ніж тягнути залежність,
   яку хтось зафакапить.

Хороша перевірка: «якщо цей пакет завтра закинуть — скільки коштуватиме
викинути його з проєкту?» Якщо він розлізся по 40 файлах — дорого. Тому
зовнішні бібліотеки в цьому стартері заховані за власними класами
(`ApiClient`, `TaskRepository`), а не викликаються прямо з екранів.

---

## 5. Пакети цього стартера

| Пакет | Навіщо | Без нього було б |
|---|---|---|
| `flutter_modular` | Маршрути + впровадження залежностей. Кожен модуль сам оголошує свої екрани й залежності | Один гігантський роутер і глобальні синглтони |
| `flutter_bloc` | Стан поза віджетом: екран малює те, що йому дали | `setState` у файлах на 600 рядків, логіка перемішана з версткою |
| `equatable` | Порівняння за вмістом. `TasksReady([a,b]) == TasksReady([a,b])` | Кожен `emit` перемальовував би екран, навіть із тими самими даними |
| `easy_localization` | Тексти в JSON, перемикання мови в рантаймі | Рядки, зашиті в код, і переклад як окремий пекельний рефакторинг |
| `shared_preferences` | Key-value сховище на пристрої | Своя обгортка над `NSUserDefaults`/`SharedPreferences` під кожну платформу |
| `flutter_lints` | Правила аналізатора | Половина помилок ловилася б на пристрої, а не в редакторі |

### Що ще зазвичай беруть

- **`dio`** — HTTP-клієнт. Перехоплювачі (додати токен до кожного запиту),
  таймаути, скасування, ретраї. Вбудований `http` вміє менше.
- **`freezed` + `build_runner`** — генерація моделей: `copyWith`, `==`,
  `fromJson` пишуться самі. Варте того, коли моделей стає більше десятка;
  ціною кроку кодогенерації (`dart run build_runner build`).
- **`get_it` + `go_router`** — популярна альтернатива `flutter_modular`:
  окремо DI, окремо роутинг.
- **`cached_network_image`** — картинки з мережі з кешем і плейсхолдером.
- **`flutter_launcher_icons`** — генерує іконки застосунку під усі розміри з
  одного PNG. Робити це руками — 20 файлів.
- **`google_fonts`** — зручний, але тягне шрифт **із мережі** при першому
  запуску. Без інтернету застосунок покаже системний шрифт. Для продакшну
  краще покласти `.ttf` у `assets/fonts/` і оголосити в `pubspec`.

---

## 6. Віджети

Усе на екрані — віджет. Віджет — це **незмінний опис** того, що має бути
намальовано, а не сам об'єкт на екрані. Flutter щокадру порівнює новий опис зі
старим і міняє лише різницю.

Два типи:

```dart
// Немає власного стану: намалював те, що дали в конструкторі.
class Greeting extends StatelessWidget {
  const Greeting({super.key, required this.name});

  final String name;   // final — обов'язково

  @override
  Widget build(BuildContext context) => Text('Привіт, $name');
}

// Має стан, який змінюється з часом.
class Counter extends StatefulWidget {
  const Counter({super.key});

  @override
  State<Counter> createState() => _CounterState();
}

class _CounterState extends State<Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => TextButton(
        // setState каже «перебудуй мене»
        onPressed: () => setState(() => _count++),
        child: Text('$_count'),
      );
}
```

Що варто засвоїти одразу:

- **`build` викликається часто** — щокадру анімації. Нічого важкого в ньому не
  роби: не створюй контролери, не ходи в мережу, не читай файли.
- **`const` — не косметика.** `const` віджет створюється один раз і
  пропускається під час порівняння дерева. Тому лінтер і сварить.
- **`BuildContext` — це позиція у дереві.** Через нього дістаються
  `Theme.of(context)`, `MediaQuery.of(context)`, `Navigator.of(context)`.
- **Ключі (`Key`)** потрібні у списках, які змінюються. Без них Flutter
  переплутає елементи після видалення — див. `Dismissible` у
  [`task_tile.dart`](lib/modules/tasks_module/screens/list/widgets/task_tile.dart).
- **Верстка** — це `Column` (вертикально), `Row` (горизонтально),
  `Stack` (шарами), `Expanded`/`Flexible` (поділити місце),
  `Padding`, `SizedBox`, `Center`.

---

## 7. Стан: від setState до Cubit

`setState` нормальний, поки стан живе всередині одного віджета: розгорнутий
акордеон, введений текст. Він ламається, коли той самий стан потрібен двом
екранам, або коли логіка обростає асинхронщиною.

**Cubit** — це клас, який тримає стан і віддає його потоком. Екран
підписується й малює. Cubit не знає, що таке віджет — тому його можна
протестувати без екрана (див. [`tasks_cubit_test.dart`](test/modules/tasks_cubit_test.dart),
проходить за мілісекунди).

```dart
class TasksCubit extends Cubit<TasksState> {
  TasksCubit({required TaskRepository repository})
      : _repository = repository,
        super(const TasksLoading());   // початковий стан

  Future<void> load() async {
    emit(const TasksLoading());        // emit = «ось новий стан»
    ...
    emit(TasksReady(tasks));
  }
}
```

А екран:

```dart
BlocBuilder<TasksCubit, TasksState>(
  bloc: _cubit,
  builder: (context, state) => switch (state) {
    TasksLoading()             => const CircularProgressIndicator(),
    TasksFailed(:final message) => AppMessage(...),
    TasksReady(:final tasks)   => ListView(...),
  },
)
```

Два прийоми, які варті окремої уваги:

**Стани — окремі класи, а не прапорці.** Не `{ bool isLoading; String? error;
List<Task> tasks; }` — така структура дозволяє неможливе: «завантажується і
водночас помилка». Окремі класи роблять недійсний стан невимовним. А
`sealed` (див. [`tasks_state.dart`](lib/modules/tasks_module/cubits/tasks/tasks_state.dart))
змушує компілятор перевірити, що `switch` обробив усі варіанти: додаси новий
стан і забудеш намалювати — проєкт не збереться.

**`Bloc` замість `Cubit`** — те саме, але з подіями: замість виклику
`cubit.add(...)` у стрічку летить об'єкт `AddTaskEvent`. Це дає журнал усього,
що сталося, — корисно у складній логіці, зайве у 90% екранів. Починай із
Cubit; перейти на Bloc, якщо знадобиться, — механічна робота.

---

## 8. Архітектура

Три шари. **Стрілки залежностей ідуть тільки вниз.**

```
        ┌──────────────────────────────────────────────┐
        │  modules/   — фічі: екрани, кубіти, маршрути  │
        │  widgets/   — спільні віджети                 │
        │  resources/ — тема, кольори, константи        │
        └───────────────────┬──────────────────────────┘
                            │ знає про
        ┌───────────────────▼──────────────────────────┐
        │  data/  — репозиторії та сервіси              │
        │          (сховище, мережа, платформа)         │
        └───────────────────┬──────────────────────────┘
                            │ знає про
        ┌───────────────────▼──────────────────────────┐
        │  domain/ — моделі й чиста логіка              │
        │            не знає ні про UI, ні про сховище  │
        └──────────────────────────────────────────────┘
```

Правило одне і воно жорстке: **`domain` не імпортує нічого зі `data` чи
`modules`. `data` не імпортує `modules`.** Порушив — і «просто поміняти
бекенд» перетворюється на переписування екранів.

```
lib/
├── main.dart              точка входу: ініціалізація до першого кадру
├── app.dart               MaterialApp: тема, мова, роутер
│
├── domain/
│   └── models/            Task, AppSettings — незмінні, з copyWith
│
├── data/
│   ├── services/          ApiClient — межа з зовнішнім світом
│   └── repositories/      TaskRepository, SettingsRepository
│                          єдині, хто знає, звідки беруться дані
│
├── modules/
│   ├── core_module.dart   спільні синглтони для всіх модулів
│   ├── core/              SettingsCubit — стан рівня застосунку
│   ├── routes_interface.dart
│   ├── app_module/        корінь: заставка + підключення модулів
│   ├── tasks_module/      фіча: маршрути, кубіти, екрани
│   └── settings_module/   фіча
│
├── resources/
│   ├── constants.dart
│   └── theme/             app_colors, app_text_styles, app_theme
│
├── utils/                 navigate_mixin, shared_util
└── widgets/app_core/      AppPage, AppButton, AppMessage
```

### Чому модулі

Кожна фіча — самодостатня тека: власні маршрути, власні залежності, власні
екрани. Наслідки:

- Нова фіча — **нова тека**, а не правка центрального роутера, у якому
  вічно конфліктують мерджі.
- Видалити фічу = видалити теку + один рядок в `AppModule`.
- Кубіт фічі створюється, коли модуль відкривають, і помирає, коли закривають.
  Не висить у пам'яті весь час.

Спільне живе в `CoreModule` і оголошене в `exportedBinds` — це важлива
деталь: власні `binds` модуля приватні для його інжектора, і сусідній модуль,
попросивши таку залежність, отримає `BindNotFoundException` вже в рантаймі.

### Чому маршрути — об'єкти

```dart
navigatePush(TaskDetailRoute(task));      // так
Modular.to.pushNamed('/tasksModule/detail', arguments: task);  // не так
```

Рядок компілятор не перевіряє: одруківка виявиться на живому пристрої. Об'єкт
[`RouteDestination`](lib/modules/routes_interface.dart) носить шлях і
аргументи разом, і вони не можуть розійтися.

---

## 9. Як додати нову фічу

Припустімо, потрібен екран профілю.

**1. Модель** — `lib/domain/models/profile.dart`:

```dart
class Profile extends Equatable {
  const Profile({required this.name, required this.email});
  final String name;
  final String email;
  @override
  List<Object?> get props => [name, email];
}
```

**2. Репозиторій** — `lib/data/repositories/profile_repository.dart`. Він
єдиний знає, звідки беруться дані.

**3. Зареєструвати репозиторій** у `lib/modules/core_module.dart`, якщо він
потрібен більш ніж одній фічі:

```dart
i.addSingleton(() => ProfileRepository(api: i<ApiClient>()));
```

**4. Тека модуля** — `lib/modules/profile_module/`:

```
profile_module/
├── profile_routes_config.dart      маршрути
├── profile_module.dart             binds + routes
├── cubits/profile/
│   ├── profile_cubit.dart
│   └── profile_state.dart          part of профайл-кубіта
└── screens/profile/
    └── profile_screen.dart
```

Найшвидше — скопіювати `settings_module/` і перейменувати.

**5. Підключити** в `lib/modules/app_module/app_module.dart`:

```dart
r.module(
  ProfileRoutesConfig.moduleRoute,
  module: ProfileModule(),
  transition: TransitionType.rightToLeft,
);
```

**6. Тексти** — додати ключі в `assets/translations/uk.json` **і** `en.json`.

**7. Тест** — на кубіт. Він не потребує ні емулятора, ні мережі.

Далі: `flutter analyze && flutter test`.

---

## 10. Тести

Три рівні, у порядку від найдешевшого:

| Рівень | Що перевіряє | Приклад |
|---|---|---|
| Юніт | Модель, чиста логіка | [`task_test.dart`](test/domain/task_test.dart) |
| Кубіт | Логіка екрана без екрана | [`tasks_cubit_test.dart`](test/modules/tasks_cubit_test.dart) |
| Віджет | Справжнє дерево, справжні тапи | [`task_tile_test.dart`](test/widgets/task_tile_test.dart) |

Плюс окремо найцінніший — [`app_boot_test.dart`](test/app_boot_test.dart):
піднімає застосунок цілком і проходить шлях «заставка → список». Він ловить
те, чого `flutter analyze` не бачить у принципі: забутий bind падає лише в
рантаймі, `BindNotFoundException`, вже на пристрої. Тут це видно за секунди.

Дві дрібниці, без яких тести не заводяться:

```dart
// shared_preferences ходить у платформу, якої в тесті немає
SharedPreferences.setMockInitialValues({});

// pumpAndSettle прокручує таймери й анімації, поки дерево не заспокоїться
await tester.pumpAndSettle();
```

---

## 11. Команди на щодень

```bash
flutter pub get                  # доставити залежності
flutter run                      # запустити (r = hot reload, R = restart)
flutter analyze                  # статичний аналіз. Роби перед кожним комітом
flutter test                     # усі тести
dart format lib test             # форматування. Стиль не обговорюється

flutter clean                    # коли збірка «зламалася без причини»
flutter pub outdated             # що застаріло

flutter build apk --release      # Android APK
flutter build appbundle          # Android для Google Play
flutter build ipa                # iOS для App Store (лише на macOS)
```

Перше, що робиш, коли щось поводиться дивно й незрозуміло:

```bash
flutter clean && flutter pub get
```

Приблизно в половині випадків цього досить.

---

## 12. Типові граблі

**`BindNotFoundException` у рантаймі.** Залежність оголошена в `binds`
модуля, а просить її інший модуль. Власні binds приватні — переклади в
`exportedBinds` у `CoreModule`.

**`emit` після закриття кубіта.** Асинхронна операція завершилася, коли екран
уже закрили. Тому в кожному `await`-ланцюжку є перевірка:

```dart
final result = await _repository.load();
if (isClosed) return;      // ← без цього — виняток у продакшні
emit(TasksReady(result));
```

**`BuildContext` після `await`.** Той самий випадок, але на боці віджета:

```dart
await something();
if (!context.mounted) return;   // ← обов'язково
Navigator.of(context).pop();
```

**Забутий `dispose`.** `TextEditingController`, `AnimationController`,
`StreamSubscription` треба закривати руками. Лінтери `close_sinks` і
`cancel_subscriptions` у [`analysis_options.yaml`](analysis_options.yaml)
частину цього ловлять.

**Ассет не знайдено.** Файл є, а застосунок його не бачить — не оголошений у
`pubspec.yaml`. Слеш у кінці (`assets/images/`) підхоплює тільки цю теку,
**не вкладені**: кожну вкладену треба вписати окремо.

**Список поїхав після видалення.** Немає стабільного `Key` в елементах.

**`setState` у `build`.** Нескінченний цикл перебудов. Стан міняється з
обробників подій, а не під час малювання.

**RenderFlex overflow (жовто-чорна смуга).** Вміст не влазить. Найчастіші
ліки: `Expanded`/`Flexible` всередині `Row`/`Column`, або `SingleChildScrollView`
навколо.

**iOS не збирається після додавання плагіна.**

```bash
cd ios && pod install && cd ..
flutter clean && flutter run
```

---

## Що читати далі

- [docs.flutter.dev](https://docs.flutter.dev) — офіційна документація, справді хороша
- [Widget of the Week](https://www.youtube.com/playlist?list=PLjxrf2q8roU23XGwz3Km7sQZFTdB996iG) — по одному віджету за 2 хвилини
- [dart.dev/language](https://dart.dev/language) — мова з нуля
- [pub.dev](https://pub.dev) — пакети
