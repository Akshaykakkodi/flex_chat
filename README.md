# flex_chat

A backend-agnostic Flutter chat UI package. `flex_chat` renders messages,
delivery states, pagination, and input; your app owns APIs, storage, sockets,
authentication, and retries.

## Contents

- [Features](#features)
- [Architecture](#architecture)
- [Getting started](#getting-started)
- [Usage](#usage)
- [API overview](#api-overview)
- [Custom message types](#custom-message-types)
- [Theming & localization](#theming--localization)
- [Keyboard, accessibility & responsiveness](#keyboard-accessibility--responsiveness)
- [Performance & profiling](#performance--profiling)
- [Out of scope for v1](#out-of-scope-for-v1)
- [Real-device testing checklist](#real-device-testing-checklist)
- [Publishing checklist](#publishing-checklist)
- [License](#license)

## Features

- **Immutable models & extensible message types:** Built-in `TextChatMessage`
  and `SystemChatMessage`, plus open `ChatMessage` subclassing with
  `ChatView.messageBuilders` so new message types can be added without editing
  core code.
- **No state-management or backend lock-in:** Depends only on the Flutter SDK
  and Flutter's official decoupled `material_ui` package. No `dart:io` — supports
  Android, iOS, web, Linux, macOS, and Windows.
- **Deterministic message guarantees:** Stable unique IDs, chronological
  ordering, duplicate-ID deduplication, out-of-order update guards (`revision`,
  `updatedAt`, and forward delivery chain), and safe post-dispose no-ops.
- **Anchored lazy scrolling:** Dual-sliver reversed `CustomScrollView` keeps
  reading position fixed when loading older pages or when new messages arrive
  while scrolled up; follows new messages only at the bottom or on user send.
- **Granular rebuilds:** Per-message `ValueListenable` updates rebuild only
  the changed row, tested with 10,000 messages.
- **Accessible & responsive:** Icon + label delivery states (never color
  alone), 48 dp minimum touch targets, screen-reader labels, WCAG AA light/dark
  `ThemeExtension`, reduced-motion support, selectable text, visible focus
  rings, 200% text scaling, RTL, Malayalam, emoji, and long unbroken words.
- **Safe error boundaries:** Catches sync/async throws in `onSend`, `onRetry`,
  `onLoadOlder`, `onReload`, and custom builders; shows safe copy and reports
  details to `onError` without exposing raw exceptions.

## Architecture

`flex_chat` is organized into three layers exported through one library file
(`lib/flex_chat.dart`):

1. **Models (`lib/src/models/`):** Immutable `ChatMessage`, `TextChatMessage`,
   `SystemChatMessage`, `ChatUser`, `ChatDraft`, `ChatFailure`,
   `ChatMessageStatus`, `ChatLoadState`, and `ChatErrorSource`.
2. **Controller (`lib/src/controller/`):** `ChatController` owns message
   ordering, duplicate/out-of-order guards, pagination flags, unread anchor,
   retained draft text, and per-item `ValueListenable<ChatMessage>` notifiers.
3. **Widgets & config (`lib/src/widgets/`, `lib/src/config/`):** `ChatView`,
   `MessageList`, `MessageRow`, `MessageBubble`, `MessageStatusIndicator`,
   `MessageComposer`, `DateSeparator`, `UnreadDivider`, `JumpToLatestButton`,
   `LoadOlderHeader`, `ChatLoadingView`, `ChatEmptyView`, `ChatErrorView`,
   `ChatOfflineBanner`, `ChatTheme`, and `ChatStrings`.

## Getting started

Add `flex_chat` to your `pubspec.yaml`:

```yaml
dependencies:
  flex_chat: ^0.2.0
```

Requirements:
- Dart `^3.14.3`
- Flutter `>=3.47.0` (uses the decoupled `material_ui` package)

## Usage

**Controller ownership:** Your host widget or service **creates, owns, and
disposes** `ChatController`. `ChatView` never disposes a controller passed to
it.

```dart
import 'package:flex_chat/flex_chat.dart';
import 'package:material_ui/material_ui.dart';

class ConversationPage extends StatefulWidget {
  const ConversationPage({super.key, required this.userId});
  final String userId;

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final _controller = ChatController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ChatView(
        controller: _controller,
        currentUserId: widget.userId,
        onSend: (draft) => repo.send(draft),
        onRetry: (message) => repo.retry(message.id),
        onLoadOlder: () => repo.loadOlder(),
        onReload: () => repo.loadInitial(),
        onRequestMessage: (id) => repo.fetchMessageById(id),
        onEdit: (message, newText) => repo.edit(message.id, newText),
        onDelete: (message) => repo.delete(message.id),
        canEdit: (message) => message.sender.id == widget.userId,
        canDelete: (message) => message.sender.id == widget.userId,
        onError: (error, stackTrace, source) {
          // Log or report safely to your telemetry service.
        },
      ),
    );
  }
}
```

See the full interactive demo in [`example/`](example/README.md) with a
`FakeChatRepository` simulating slow networks, offline mode, send/page
failures, RTL, and 10,000 messages.

## API overview

| `ChatController` method | Behavior |
| --- | --- |
| `insert(message)` | Inserts chronologically; delegates to `update` on duplicate ID. |
| `update(message)` | Replaces in place; ignores lower `revision`, older `updatedAt`, or backward delivery regressions (always allows `sending ↔ failed`). |
| `remove(id)` | Removes by ID and clears `firstUnreadMessageId` if it matched. |
| `prepend(messages, {hasMoreOlder})` | Atomically deduplicates, sorts, and merges an older page. |
| `replaceAll(messages, ...)` | Atomically swaps the entire history. |
| `setLoadState / setOffline / setLoadingOlder / setHasMoreOlder / setLoadOlderError` | Drives loading, empty, offline, full error, and inline pagination retry UI. |
| `setFirstUnreadMessageId / clearUnreadDivider` | Controls the unread divider anchor. |
| `setDraft / clearDraft` | Retains composer draft text across rebuilds, rotation, and resize. |
| `listenableFor(id)` | Returns a per-message `ValueListenable<ChatMessage>` for isolated row updates. |

All mutators are safe no-ops after `dispose()`.

## Custom message types

Subclass `ChatMessage` and pass a builder in `ChatView.messageBuilders`:

```dart
final class PollMessage extends ChatMessage {
  const PollMessage({
    required super.id,
    required super.sender,
    required super.createdAt,
    required this.question,
  });

  final String question;
}

ChatView(
  controller: _controller,
  currentUserId: userId,
  messageBuilders: {
    PollMessage: (context, message, viewContext) {
      final poll = message as PollMessage;
      return Text(poll.question);
    },
  },
);
```

## Theming & localization

- Register `ChatTheme.light()` / `ChatTheme.dark()` in `ThemeData.extensions`
  or pass `ChatView.theme`.
- Pass a localized `ChatStrings(...)` to translate all visible text and
  screen-reader labels.
- Supply `dateFormatter` and `timeFormatter` for locale-specific date/time
  formatting.

## Keyboard, accessibility & responsiveness

- **Web & desktop:** `Enter` sends; `Shift+Enter` inserts a newline; message
  text is selectable; focus rings use `ChatTheme.composerFocusBorderColor`.
- **Mobile:** `Enter` inserts a newline on soft keyboards; Send and Retry
  controls enforce at least **48×48 dp** touch targets.
- **Delivery states:** Every state (`sending`, `sent`, `delivered`, `read`,
  `failed`) renders both an **icon and a text label**, never color alone.
- **Responsive layout:** Sized from `LayoutBuilder` constraints; tested at
  320, 600, 1024, and 1440 px with `maxBubbleWidth` and `maxContentWidth` caps.
- **Motion:** Respects `MediaQuery.disableAnimationsOf(context)`.

## Performance & profiling

Automated tests verify that loading 10,000 messages builds lazily (`< 60` rows
initially) and that updating a single message's status rebuilds only that row.

To measure real frame times on your target device:

```sh
cd example
flutter run --profile
```

Open the overflow menu, tap **Load 10,000 messages**, and scroll rapidly while
observing the app bar frame-time readout or Flutter DevTools.

## Out of scope for v0.2

Attachments, voice notes, reactions, markdown, AI streaming, calls, and
backend/storage code are intentionally excluded from v0.2. `ChatMessage` is
designed to be extended for these features without modifying core widgets.

## Replies & message actions (v0.2.0)

- **Swipe to reply:** Mirrors automatically in RTL and ignores drags starting
  within 24 px of viewport edges so system back gestures always win.
- **Jump to original:** Tapping a quote scrolls to the original and highlights
  it. If unloaded, `onRequestMessage(id)` is called with inline loading and
  unavailable states.
- **Triggers:** Long press (touch), right-click or hover button (web/desktop),
  `Shift+F10` / `ContextMenu` key, and screen-reader custom semantics actions.
- **Permissions:** `Edit` and `Delete` appear only when both their callback and
  `canEdit` / `canDelete` allow it. Customize or reorder actions using
  `messageActionsBuilder(message, defaultActions)`.
- **Editing & deleting:** Editing happens in the composer and restores the
  earlier draft and reply target on cancel or success (keeps text on error).
  Deleting asks for confirmation and renders a deleted placeholder once the host
  updates `isDeleted: true`.

## Real-device testing checklist

Automated tests verify layout, scroll anchoring, error handling, semantics,
contrast math, and golden snapshots in headless mode. Before shipping to
production, verify on real hardware:

- Physical Android & iOS soft keyboards (Malayalam IME composition, keyboard
  open/close animation, notch/gesture-bar safe areas, rotation).
- TalkBack (Android) and VoiceOver (iOS) announcement order and focus traversal.
- System 200% dynamic text scaling and Reduced Motion toggles.
- Web/desktop browsers: `Enter` vs `Shift+Enter`, mouse wheel/trackpad scroll
  momentum during pagination, and text selection/copy.
- Profile-mode frame times (`flutter run --profile` in `example/`) on a
  mid-range phone while scrolling 10,000 messages.

## License

MIT — see [LICENSE](LICENSE).
