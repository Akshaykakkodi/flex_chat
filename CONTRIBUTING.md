# Contributing to `flex_chat`

Thank you for helping improve `flex_chat`!

## Design principles

- Keep `flex_chat` **backend-agnostic**: no networking, persistence, auth, or
  state-management dependencies.
- Maintain **zero `dart:io` imports** so Android, iOS, web, and desktop all
  work identically.
- Keep public exports in the single library file `lib/flex_chat.dart` and all
  implementation files under `lib/src/`.
- Support custom message types by extending `ChatMessage` and registering
  builders in `ChatView.messageBuilders` rather than editing core widgets.
- Every interactive control must keep at least a **48×48 dp** touch target,
  readable contrast (WCAG AA), and clear icon + text state indicators.
- Never swallow exceptions silently and never show raw exception strings to
  end users.

## Local checks before opening a PR

```sh
dart format --output=none --set-exit-if-changed lib test example
flutter analyze
flutter analyze example
flutter test
dart doc --dry-run
dart pub publish --dry-run
```

If your change intentionally alters visual layout or theme tokens, update the
golden baselines and include a screenshot summary in your PR:

```sh
flutter test --update-goldens test/golden/chat_view_golden_test.dart
```

## Reporting bugs & feature requests

Please open an issue describing:
- Flutter / Dart version (`flutter --version`)
- Target platform(s) and viewport width
- Steps to reproduce or a minimal `ChatView` snippet
- Expected vs. actual behavior
