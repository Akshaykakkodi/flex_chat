/// High-level loading state of the chat screen, controlled by the host app.
enum ChatLoadState {
  /// No load has started yet.
  initial,

  /// Initial chat history is currently being fetched.
  loading,

  /// Messages (or an empty state) are ready to display.
  ready,

  /// Loading the chat failed and no content is available to display.
  error,
}

/// Identifies which host callback or builder threw a caught error.
enum ChatErrorSource {
  /// The `onSend` callback threw synchronously or returned a failing future.
  send,

  /// The `onRetry` callback threw synchronously or returned a failing future.
  retry,

  /// The `onLoadOlder` callback threw synchronously or returned a failing future.
  loadOlder,

  /// The `onReload` callback threw synchronously or returned a failing future.
  reload,

  /// A custom message or state builder threw during build.
  builder,
}
