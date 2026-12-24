# flex_chat Example

An interactive Flutter demo app showcasing `flex_chat` with a simulated
backend repository (`FakeChatRepository`).

## Running the example

```sh
cd example
flutter pub get
flutter run
```

To run on web or desktop:

```sh
flutter run -d chrome
flutter run -d windows   # or macos / linux
```

## Simulation controls

Use the app bar buttons and overflow menu to exercise every state:

- **Light / Dark mode** toggle (`ChatTheme.light()` / `ChatTheme.dark()`).
- **LTR / RTL** direction toggle.
- **Offline mode** — shows the offline banner and fails sends/pagination.
- **Slow network** — adds ~1.4 s latency to test loading spinners and
  double-send protection.
- **Fail next send / edit / delete / older-page load / quoted-message fetch** — exercise every safe error boundary and inline retry state.
- **Simulate incoming message / Malayalam message** — test scroll anchoring
  while scrolled up and the Jump-to-latest badge.
- **Replies & actions** — swipe a message (mirrored in RTL) to reply, tap the
  quoted reply to `#42` to test unloaded message fetching via
  `onRequestMessage`, or long-press / right-click / hover to Copy, Edit,
  Delete, or run the custom **Log message ID** action.
- **Load 10,000 messages** — populate 10,000 messages to inspect lazy
  scrolling and frame timings.
- **Show full error state / Show empty state**.

## Profile-mode frame-time check

```sh
cd example
flutter run --profile
```

Select **Load 10,000 messages** from the menu, scroll rapidly through history,
and watch the frame-time readout in the app bar (or open Flutter DevTools).
