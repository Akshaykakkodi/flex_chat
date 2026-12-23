## 0.1.0

* Initial production release of `flex_chat`.
* Added immutable message models (`ChatMessage`, `TextChatMessage`, `SystemChatMessage`, `ChatUser`, `ChatDraft`, `ChatFailure`, `ChatMessageStatus`).
* Added `ChatController` with chronological sorting, `insert`, `update`, `remove`, `prepend`, `replaceAll`, duplicate-ID and out-of-order guards, per-item `ValueListenable` updates, and post-dispose safety.
* Added `ChatView` with grouped bubbles, avatars, timestamps, date separators, unread divider, jump-to-latest button, multiline composer (draft retention, double-send protection, Enter/Shift+Enter on web/desktop), and icon+label delivery states.
* Added anchored dual-sliver lazy scrolling for zero-shift older-page loading and 10,000+ message scalability.
* Added loading, empty, offline, full error, and inline load-older retry states with safe callback error boundaries (`onError`).
* Added WCAG AA `ChatTheme` (`ThemeExtension`) light/dark presets, translatable `ChatStrings`, RTL/Malayalam/emoji support, unit/widget/golden tests, and interactive example app.
