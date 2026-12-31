# Working on this project with an AI assistant

Rules and knowledge for anyone — human or AI — changing the code, including
after a fork.

This file is **not a backlog**. What is done, what is left and what was
deferred is the business of whoever works on the fork; keep it elsewhere.

If this repository is a fork of `https://github.com/lolvalolee/trainer`, check
whether the upstream has changes worth merging before working on a task.

This is a **Flutter client for personal planning**: calendar events, habits,
regular (repeating) events, trainings, exercises, notes, custom forms,
conditions, rewards and reward point types, user statuses, scripts and API
keys. About twenty feature modules, one folder each (`app_module` is the root,
`core_module` the shared injector, the rest are features).

## Orientation

```
lib/
├── main.dart              entry point: initialisation before the first frame
├── app.dart               MaterialApp: theme, locale, router, auth guard
├── domain/models/         immutable models with copyWith / Equatable
├── data/
│   ├── services/          one BaseApi subclass per resource
│   └── repositories/      the only places that know where data comes from
├── modules/               one folder per feature
│   ├── core_module.dart   shared singletons, exportedBinds
│   ├── routes_interface.dart
│   └── <feature>_module/  routes, cubits, screens
├── resources/             constants, theme
├── utils/                 navigation, time, crypto helpers
└── widgets/app_core/      shared widgets
```

Where to start reading: `lib/main.dart` → `lib/app.dart` (boot, router, auth
guard), then `lib/modules/routes_interface.dart` (how navigation is described)
and `lib/modules/core_module.dart` (what is shared between modules).

## Terminology

- **`extra_data`** — a flat `Map<String, dynamic>?` on many models, filled in
  by the user. See **What you can and cannot change** and **Encrypted fields**.

## What you can and cannot change

**There is no backend in this repository, and no access to one.** A new
endpoint, a new field on the server, or a changed response cannot be shipped
from here — so in practice very little can be invented.

**The exception is `extra_data`.** When a screen needs a field the backend does
not have, the field is added **on the frontend** and its value is sent under a
key of your choosing inside `extra_data`. No server change is needed:
`extra_data` is a free-form flat map (see **Encrypted fields**), stored as typed
and filterable with `extra_data__<key>`.

The limits, so this does not turn into inventing a schema:

- **one level only** — scalars, no nested objects;
- **the key must be stable** — filtering and later code rely on it;
- **`Condition` is the exception**: its `extra_data` keys are condition
  parameters from `ConditionField`, not free-form names;
- **never secrets** — `extra_data` is not encrypted.

## Encrypted fields

Some values are encrypted **on the device before they are sent** and decrypted
after the response comes back. All of it lives in one widget:
`lib/widgets/app_core/encrypted_text_field.dart`. A form does not encrypt or
decrypt anything itself — it only decides what to send:

```dart
switch (_title) {
  case EncryptedValueUnchanged(): /* not touched -> not in the body        */
  case EncryptedValueCleared():   /* cleared     -> send null              */
  case EncryptedValueChanged(:final value): /* send {value, keys}          */
}
```

**How it works.** The value is encrypted with the passwords of the selected
keys in selection order (`CryptoJsAes.encrypt`) and decrypted through
`LocalizedValue.deciphered` with passwords from `KeyVaultRepository`. The keys
the value was encrypted with are kept in `LocalizedValue.keys`.

**The model type is `LocalizedValue`** (`lib/domain/models/localized_value.dart`):
`value` is the stored text — the plain string, or the ciphertext when the field
is encrypted — and `keys` is the list of key names or `null`. Any text field of
the backend has this shape, so `name.value` and `name.keys` is how it is read
everywhere.

**Rules the widget enforces itself** — forms must not repeat them:

- **No key password → the field is `disabled`.** Not decrypted means not
  editable at all. `"not decrypted"` is a **rendering placeholder** only; it is
  never saved.
- **No password → no comparison and nothing to send.** The question "was the
  field changed?" exists only for an active field.
- **Keys are restored when the key list loads, not in `initState`.**
  `EncryptionKeysCubit.load()` is async and the list is still empty on the
  first frame.
- **A key without a password is shown red** in `KeysMultiSelect`
  (`colorScheme.error`).
- **Key passwords live in memory only** (`KeyVaultRepository`); a page reload
  clears them. That is intentional, not a defect.

**Rules for sending:**

- **`PATCH` is a diff.** An untouched field is **not** in the body (neither
  `value` nor `keys`); only the difference from the original value is sent.
- **Cleared field** (empty after `trim()`) → send `null` instead of the JSON
  object. The server decides whether to accept it or return an error; its
  `detail` is shown as is, no wording of our own.
- **`PUT` is the exception.** With a full replacement "not touched" means
  "send the previous value", otherwise the server would wipe the field.
- **`extra_data` is not encrypted** — it is arbitrary user data, whatever was
  typed is stored. Never put secrets there.

**What `extra_data` is.** A **flat** `Map<String, dynamic>?` on many models
(`Event`, `Exercise`, `Training`, `TrainingExercise`, `Condition`,
`PointType`, ...). The user fills it in for themselves; the app and the library
do not interpret it and do not reserve key names.

- **One level only** — values are scalars (`String`, `int`, `bool`, an ISO
  datetime), never nested objects.
- **It exists for filtering.** The backend accepts `extra_data__<key>` query
  parameters, including lookups; `__` is the operator separator, so a key name
  cannot contain it.
- **One exception, and it is important:** for `Condition` the keys are **not**
  free-form — they are the condition's action parameters, listed in
  `lib/domain/models/condition.dart` (`ConditionField`). Adding a condition
  means picking a key from there, not inventing one.
- The user edits it through `ExtraFieldRow`
  (`lib/widgets/app_core/extra_field_row.dart`), reused by the event, point
  type and exercise forms.
- **Deleting a key in use is the server's business**, not the frontend's: keys
  are per user, and a "foreign or deleted key" is not handled on the client.

**To prefill a value programmatically** (a training copying a regular event's
title, for example) use `EncryptedFieldPrefill`.

**Showing a decrypted value outside a form.** In a list or on a details screen
use `DecipheredText` (`lib/widgets/app_core/deciphered_text.dart`), not
`value.deciphered(passwordFor)` written by hand:

```dart
DecipheredText(value: reward.name, style: theme.textTheme.titleSmall, emptyText: '…')
```

It rebuilds **itself** when a password is entered, so the whole screen does not
have to be rebuilt and a `"not decrypted"` placeholder is never left behind.

**Where the password event comes from.** Not from `EncryptionKeysCubit`: it
holds only the **list** of keys (`id`, name, check phrase) and emits nothing
when a password is typed. Passwords live in `KeyVaultRepository`, which is a
`ChangeNotifier` — `save`, `remove` and `clear` notify. Anything that shows
decrypted text listens to the repository, not to the cubit. `EncryptedTextField`
does the same internally, which is why it refreshes on its own.

The current route is read in `lib/utils/navigate_mixin.dart`; the pieces
themselves are described below: **Code skeleton**, **Encrypted fields**,
**Errors**.

## Adding a field

Two cases, and they differ in where the field actually goes.

**A field the backend already returns** — a model field:

- the model is an immutable class with `Equatable`, a `const` constructor and a
  `factory fromJson`; every field is `final` and listed in `props`, otherwise
  equality breaks silently;
- JSON is read through the helpers in `lib/utils/json.dart` (`asMap`, etc.), not
  by casting: on web a map arrives as `ImmutableMap`;
- `id` is read as `(json['id'] as num?)?.toInt() ?? 0`: `id == 0` means
  "not created yet", not an error;
- a model is never mutated in place — a change means a new instance.
  `copyWith` exists only on models edited locally (settings, session, custom
  forms); do not add it just to change a field once;
- a field the server computes (for example `PointType.totalAmount`) is not sent
  back — it is described as read-only in the model doc comment;
- models carry no `toJson`: requests are built in the api by hand, field by
  field. That is deliberate — `PATCH` sends only what changed, so a model-wide
  serialiser would send the whole object. The two exceptions are value objects
  that are sent whole inside a request body: `LocalizedValue` and
  `CustomFormItem`.

**A field the backend does not have** — goes to `extra_data`, under a key of
your choosing:

- nothing changes in the model: `extraData` is already a `Map<String, dynamic>?`
  read with `asMap(json['extra_data'])`;
- the api passes the map straight into the body under `'extra_data'`; adding
  `'reps': 12` to it is all it takes for the value to be stored and filtered
  with `extra_data__reps`;
- it is edited in the form through `ExtraFieldRow`
  (`lib/widgets/app_core/extra_field_row.dart`), the same widget the event,
  point type and exercise forms reuse.

Do not invent a top-level model field for something the server will not return:
it will be `null` on every fetched object and silently ignored on save.

## Cubits and state

A screen's state lives in a cubit under `<feature>_module/cubits/<name>/`:
one class for the state (a `part` of the cubit file) and one cubit per
feature — the list, the details, the form.

- The state class is **`sealed`** and extends `Equatable`, so a `switch` over
  it is checked by the compiler. A list screen normally has `Loading`,
  `Ready(data)` and `Failed(message)`.
- **Errors of actions live in the state, not in a separate state.** Saving,
  deleting or reloading a script does not throw the list away: `Ready` carries
  an `error: String?` next to the data and a `withError(...)` copy, and the
  screen takes it once with `takeError()` — the cubit emits the same state with
  `error: null` after handing it out. A `Failed` state is for "there is nothing
  to show", an error field is for "the list is fine, the action was not".
- `if (isClosed) return;` before every `emit` after an `await`: the screen may
  be gone by the time the response arrives.
- A reloading `load()` must not fall back to `Loading` when data is already
  there — keep it on screen and swap it when the fresh copy arrives.
- Cubits are often singletons (`exportedBinds`): reopening a screen finds the
  previous state in memory, and that is expected.
- `AuthApiException` and `StateError` are the two catches; the message is the
  text from the server (see **Errors**), not a wording of our own.

## Text and translation

UI strings come from `easy_localization` with three locales (`uk`, `en`, `ru`,
English as fallback): `assets/translations/*.json`, read in code as
`'common.add'.tr()`. The keys are shared, so **never delete or rename one** —
a missing key is not a crash but the raw key shown on screen instead of the
text.

The three JSON files are written by someone else and kept in sync by hand: a
key present in one locale and missing in another stays untranslated in that
locale, which is not a bug in the code.

## Boot and the first frame

`lib/main.dart` holds only what must exist **before the first frame** — no
application logic:

- `WidgetsFlutterBinding.ensureInitialized()` first: plugins (storage,
  localisation) must not touch the platform while the channel is still closed;
- timezone data, then `EasyLocalization.ensureInitialized()`;
- `runApp` wraps `App` in `ModularApp(module: AppModule())` — that is what
  switches on the router and the injector — and in `EasyLocalization`.

Application initialisation is **not** in `main.dart`: it is `_initialise()` in
`lib/app.dart`, run once from `addPostFrameCallback` in `initState` (binds are
already registered by then). It loads the token, settings and encryption keys,
and only then sets `_ready`, which is what builds the router.

The point of the flag: a page reload on a deep route (F5) must not reach the
API before the token is read from disk — otherwise every request fails with
"no access token". That is why initialisation lives in `App`, not on the splash
screen it used to be.

Version check and the user socket start **after** that, in parallel: neither
should hold the router back.

Anything that must be available to the first screen (a repository, a cubit)
belongs in `CoreModule`, not in `main()`.

## Where to put a new screen

Before creating anything, decide which of the three cases it is:

1. **A screen of an existing feature** — a new file in that module's
   `screens/<name>/`, a route class next to the module's other routes, and a
   cubit under `cubits/`. No new module.
2. **A feature that does not exist yet** — a new
   `lib/modules/<name>_module/`, wired with one line in
   `lib/modules/app_module/app_module.dart`.
3. **A dialog or a bottom sheet** — not a route at all. Put it in the module
   that opens it, next to the screen.

A route is registered where its module already registers routes; do not add a
second place for registration.

## Code skeleton

**Three layers, dependencies point downwards only:** `modules` → `data` →
`domain`. `domain` knows nothing about UI or storage; `data` knows nothing
about `modules`.

**A new feature is a new folder** `lib/modules/<name>_module` with its own
routes, screens and cubits. Copying an existing module and renaming it is
faster than starting from scratch. Wiring it up is one line in
`lib/modules/app_module/app_module.dart`. Removing a feature is deleting that
folder and that line.

**A module's own `binds` are private** to its injector: a sibling module asking
for one gets `BindNotFoundException` at runtime. Shared dependencies are
declared in `CoreModule` in `exportedBinds`.

**Routes are objects** (`RouteDestination`,
`lib/modules/routes_interface.dart`), not strings: a string is not checked by
the compiler, an object carries the path and the arguments together.

**APIs extend `BaseApi`** (`data/services/base_api.dart`) — it provides `dio`,
`baseUrl`, `defaultBaseUrl` and `url(path)`; a service declares only its
`_path` and its methods. Repositories are the only ones that know where data
comes from; `AuthRepository.tokenOrThrow` is the single place that fails
without a token.

**Reuse the shared widgets** (`lib/widgets/app_core/`) instead of writing a
copy next to your screen: `AppPage`, `AppMessage`, `AppNotice`, `AppButton`,
`SubmitButton`, `EncryptedTextField`, `KeysMultiSelect`, `DecryptKeyDialog`,
`DatetimeField`, `TagsMultiSelect`, `ExtraFieldRow`.

**Action menus go through `showActionsDialog`** (`actions_dialog.dart`).
`DialogAction` describes an item (label, icon, destructive, `value`) and the
dialog decides how to draw it. It can be extended without touching the dialog:
`builder` gives an item its own look, `onTap` handles it inside. By default the
dialog returns `value` and the screen switches on its own enum, so a new item is
a new enum value, a new list entry and a new branch.

## Scripts

A **script** is a Python file the backend runs on the user's behalf. It is not
Dart and not part of this app:

- the user points the backend at a repository with Python files — the app only
  stores and edits that repository setting (`PrivateSettings.handler_repo`),
  lists scripts and runs them;
- the backend imports a script and calls its `handle()` entry point, passing
  the user's token — so every request the script makes is the user's request;
- parameters reach a script through the `handler_extra_data` environment
  variable, as JSON.

So `scripts_module` in the client edits **settings and triggers**, never the
script code itself. Do not try to run, parse or validate a script on the Flutter
side: that belongs to the backend and to the repository it points at.

## Tests

Tests live in `test/` and run with `flutter test`.

They are **regression tests, not coverage**: each one guards a concrete thing
that used to be broken, and the file says which one in its doc comment. For
example `auth_guard_test` pins the `onError` branch (a 401 arrives there, not
in `onResponse`) and `training_skip_test` pins `extra_data.skipped` reaching
the model, which broke on web where `is Map<String, dynamic>` returned false.

So: add a test when a change fixes something that could silently come back,
and write down in the test what broke. Do not add a test for every getter.

## What is not worth adding

The list above says what to reuse. This is the other half: paths that look
convenient and are not.

- **A copy of a shared widget** next to a screen ("it only differs a little").
  The copy drifts and the fix lands in one of the two.
- **`toJson` on a model** — see **Adding a field**.
- **A top-level model field for something the server does not return** — it is
  `null` everywhere and ignored on save. Use `extra_data`.
- **A new module for one screen.** A module is a route subtree with its own
  injector; a screen that belongs to an existing feature goes into that
  module's `screens/`.
- **A new shared singleton** outside `CoreModule` when two modules need it — it
  cannot be reached across modules any other way.
- **A wording of our own for a server error** — show `detail`.

## Errors: show the server's text

The server explains the error: it returns `detail`, and **that text is what is
shown**. Do not invent messages of your own.

**`apiErrorMessage(e, what:)`** (`data/services/api_error.dart`) is the single
place where a `DioException` turns into text. Priority: the server's `detail` →
generic wording for timeouts and connection failures → the `what` phrase of the
specific api. If there is a response but no `detail`, the status code is
reported: guessing the cause is not allowed. `apiException(e, what:)` in the
same file builds an `AuthApiException` with the text **and** the HTTP status.

**Cubits keep the error and hand it out once** — `takeError()`,
`takeSaveError()`, `takeConditionError()`. The screen shows it through
`AppMessage(title: ..., subtitle: message)`, not a template of its own.

**"Session expired" codes live in `AuthGuard.expiredCodes`**
(`data/services/auth_guard.dart`). To make a new code (403, for example) lead
to the expired-session screen, it is added **to that set only** — the
interceptor and the listeners know nothing else about codes. The check is
present in **both** dio handlers (`onResponse` and `onError`): with the default
`validateStatus` a 401 arrives through `onError`, and `onResponse` is called for
2xx only. Without the `onError` branch a token rejection is not caught at all.
