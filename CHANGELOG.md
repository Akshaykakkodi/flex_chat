## 0.2.0

* **Breaking change (exhaustive switches only):** Added `edit`, `delete`,
  `requestMessage`, and `action` values to `ChatErrorSource`.
* Added **replies**:
  * Immutable `ChatReplyReference` model attached to `ChatDraft.replyTo` and
    `ChatMessage.replyTo`.
  * RTL-mirrored `SwipeToReply` with 24 px edge exclusion so it never fights
    system back gestures, vertical scrolling, or cross-message text selection.
  * `ReplyPreviewBar` above the composer (retained with the draft across
    rebuilds and failures).
  * `ReplyQuote` inside bubbles showing live edited/deleted originals when
    loaded, or immutable snapshot text otherwise.
  * Jump-to-original with off-screen scrolling, `onRequestMessage(id)` loading
    for unloaded originals, unavailable state, and reduced-motion-safe highlight.
* Added **message actions, editing, and deletion**:
  * `ChatMessageAction`, `resolveMessageActions`, live `showMessageActionsSheet`
    (auto-refreshes on update and auto-closes on remove/delete), and
    `MessageActionTrigger` (long press, right-click, hover button, `Shift+F10` /
    `ContextMenu`, and `CustomSemanticsAction`).
  * Strict host permission gating (`onEdit` + `canEdit`, `onDelete` +
    `canDelete`) and full customization via `messageActionsBuilder`.
  * Composer editing mode saving and restoring prior draft and reply target on
    cancel/save, preserving edited text on error, and auto-cancelling when the
    target is removed or deleted.
  * Accessible delete confirmation dialog with WCAG AA contrast in light and
    dark themes, `"This message was deleted"` placeholder, and `"Edited"` label.
* Switched message body text from per-bubble `SelectableText` to `Text` inside
  a single `SelectionArea` around the message list for smoother swipes and
  cross-message text selection.
* Added new `ChatStrings` copy and optional nullable `ChatTheme` tokens
  (backwards-compatible with 0.1.0 `ChatTheme(...)` calls).
* Updated `example/` app, README, and golden tests.

## 0.1.0

* Initial production release of `flex_chat`.
* Added immutable message models (`ChatMessage`, `TextChatMessage`, `SystemChatMessage`, `ChatUser`, `ChatDraft`, `ChatFailure`, `ChatMessageStatus`).
* Added `ChatController` with chronological sorting, `insert`, `update`, `remove`, `prepend`, `replaceAll`, duplicate-ID and out-of-order guards, per-item `ValueListenable` updates, and post-dispose safety.
* Added `ChatView` with grouped bubbles, avatars, timestamps, date separators, unread divider, jump-to-latest button, multiline composer (draft retention, double-send protection, Enter/Shift+Enter on web/desktop), and icon+label delivery states.
* Added anchored dual-sliver lazy scrolling for zero-shift older-page loading and 10,000+ message scalability.
* Added loading, empty, offline, full error, and inline load-older retry states with safe callback error boundaries (`onError`).
* Added WCAG AA `ChatTheme` (`ThemeExtension`) light/dark presets, translatable `ChatStrings`, RTL/Malayalam/emoji support, unit/widget/golden tests, and interactive example app.
