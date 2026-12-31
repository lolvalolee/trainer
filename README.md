# Trainer

A Flutter client for personal planning: calendar events, habits, regular
events, trainings, exercises, notes, conditions, rewards, API keys, scripts and
encrypted fields.

The project is meant to be **taken and adapted**, not continued as a product.
Fork it, point it at your own backend, add the features you need, remove the
ones you do not.

```bash
flutter pub get
flutter run          # on a connected device or emulator
flutter test         # all tests must pass
flutter analyze      # must print "No issues found!"
```

## Structure

Three layers, dependencies pointing downwards only:

| Folder | Contains |
|---|---|
| `lib/domain/` | models and pure logic, no UI and no storage |
| `lib/data/` | services and repositories, the only ones talking to the network |
| `lib/modules/` | one folder per feature: screens, cubits, routes |
| `lib/widgets/app_core/` | shared widgets |
| `lib/resources/` | constants and theme |

A new feature is a new folder under `lib/modules/`, not an edit of a central
router. Copy an existing module, rename it, register it in `app_module.dart`.

## Encrypted fields

Some values are encrypted on the device before they are sent and decrypted
after they come back. This lives in one widget,
`lib/widgets/app_core/encrypted_text_field.dart`; a form only decides what to
send. Key passwords are kept in memory only.

## Working with AI assistants

`AGENTS.md` holds the knowledge needed to extend this project: how the code is
structured, where the extension points are, and the non-obvious rules that are
easy to break — encrypted fields, the module skeleton, and error handling. It
is written for an AI assistant, so the most reliable way is to simply ask one
about the project: the rules it follows are in that file.

## Further reading

- [docs.flutter.dev](https://docs.flutter.dev)
- [bloclibrary.dev](https://bloclibrary.dev) — the state management used here
- [flutter_modular](https://modular.flutterando.com.br) — routing and DI
