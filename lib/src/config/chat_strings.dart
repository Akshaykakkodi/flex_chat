import 'package:flutter/foundation.dart';

/// Immutable, translatable UI copy and accessibility labels for `ChatView`.
///
/// Pass a localized [ChatStrings] instance to `ChatView.strings` to adapt all
/// visible text and screen-reader announcements without modifying widgets.
@immutable
class ChatStrings {
  /// Creates a set of localized chat strings with English defaults.
  const ChatStrings({
    this.inputHint = 'Type a message…',
    this.inputLabel = 'Message input',
    this.sendLabel = 'Send message',
    this.retryLabel = 'Retry',
    this.retryMessageLabel = 'Retry sending message',
    this.loadingLabel = 'Loading messages…',
    this.emptyTitle = 'No messages yet',
    this.emptySubtitle = 'Start the conversation by sending a message.',
    this.errorTitle = 'Something went wrong',
    this.errorSubtitle = 'We could not load messages right now.',
    this.offlineBanner = 'You are offline. Messages may wait to send.',
    this.loadOlderLabel = 'Loading older messages…',
    this.loadOlderError = 'Could not load older messages.',
    this.sendError = 'Could not send message. Please try again.',
    this.retryError = 'Could not retry message. Please try again.',
    this.jumpToLatest = 'Jump to latest',
    this.unreadDivider = 'New messages',
    this.todayLabel = 'Today',
    this.yesterdayLabel = 'Yesterday',
    this.statusSending = 'Sending',
    this.statusSent = 'Sent',
    this.statusDelivered = 'Delivered',
    this.statusRead = 'Read',
    this.statusFailed = 'Failed',
    this.unknownMessage = 'Unsupported message type',
    this.youLabel = 'You',
    this.composerShortcutHint = 'Press Enter to send, Shift+Enter for new line',
    this.dismissLabel = 'Dismiss',
  });

  /// Placeholder hint displayed in the empty message composer.
  final String inputHint;

  /// Screen-reader label for the message input field.
  final String inputLabel;

  /// Tooltip and screen-reader label for the send button.
  final String sendLabel;

  /// Short label for generic retry buttons.
  final String retryLabel;

  /// Screen-reader label for the retry button on a failed message.
  final String retryMessageLabel;

  /// Label displayed during initial chat loading.
  final String loadingLabel;

  /// Title displayed when the conversation has no messages.
  final String emptyTitle;

  /// Supporting text displayed under [emptyTitle].
  final String emptySubtitle;

  /// Safe fallback title displayed when loading fails.
  final String errorTitle;

  /// Safe fallback subtitle displayed when loading fails.
  final String errorSubtitle;

  /// Banner message displayed when `ChatController.isOffline` is `true`.
  final String offlineBanner;

  /// Screen-reader label for the older-history loading spinner.
  final String loadOlderLabel;

  /// Safe inline message shown when paginating older history fails.
  final String loadOlderError;

  /// Safe message shown when `onSend` throws or rejects.
  final String sendError;

  /// Safe message shown when `onRetry` throws or rejects.
  final String retryError;

  /// Label and tooltip for the jump-to-latest button.
  final String jumpToLatest;

  /// Text shown on the unread divider line.
  final String unreadDivider;

  /// Date separator label for today's messages.
  final String todayLabel;

  /// Date separator label for yesterday's messages.
  final String yesterdayLabel;

  /// Visible and spoken label for `ChatMessageStatus.sending`.
  final String statusSending;

  /// Visible and spoken label for `ChatMessageStatus.sent`.
  final String statusSent;

  /// Visible and spoken label for `ChatMessageStatus.delivered`.
  final String statusDelivered;

  /// Visible and spoken label for `ChatMessageStatus.read`.
  final String statusRead;

  /// Visible and spoken label for `ChatMessageStatus.failed`.
  final String statusFailed;

  /// Safe fallback text shown for unregistered custom message types.
  final String unknownMessage;

  /// Spoken sender label for messages authored by the current user.
  final String youLabel;

  /// Accessibility hint describing keyboard submission on web and desktop.
  final String composerShortcutHint;

  /// Screen-reader label for dismissing inline error banners.
  final String dismissLabel;

  /// Returns a copy of these strings with selected fields replaced.
  ChatStrings copyWith({
    String? inputHint,
    String? inputLabel,
    String? sendLabel,
    String? retryLabel,
    String? retryMessageLabel,
    String? loadingLabel,
    String? emptyTitle,
    String? emptySubtitle,
    String? errorTitle,
    String? errorSubtitle,
    String? offlineBanner,
    String? loadOlderLabel,
    String? loadOlderError,
    String? sendError,
    String? retryError,
    String? jumpToLatest,
    String? unreadDivider,
    String? todayLabel,
    String? yesterdayLabel,
    String? statusSending,
    String? statusSent,
    String? statusDelivered,
    String? statusRead,
    String? statusFailed,
    String? unknownMessage,
    String? youLabel,
    String? composerShortcutHint,
    String? dismissLabel,
  }) {
    return ChatStrings(
      inputHint: inputHint ?? this.inputHint,
      inputLabel: inputLabel ?? this.inputLabel,
      sendLabel: sendLabel ?? this.sendLabel,
      retryLabel: retryLabel ?? this.retryLabel,
      retryMessageLabel: retryMessageLabel ?? this.retryMessageLabel,
      loadingLabel: loadingLabel ?? this.loadingLabel,
      emptyTitle: emptyTitle ?? this.emptyTitle,
      emptySubtitle: emptySubtitle ?? this.emptySubtitle,
      errorTitle: errorTitle ?? this.errorTitle,
      errorSubtitle: errorSubtitle ?? this.errorSubtitle,
      offlineBanner: offlineBanner ?? this.offlineBanner,
      loadOlderLabel: loadOlderLabel ?? this.loadOlderLabel,
      loadOlderError: loadOlderError ?? this.loadOlderError,
      sendError: sendError ?? this.sendError,
      retryError: retryError ?? this.retryError,
      jumpToLatest: jumpToLatest ?? this.jumpToLatest,
      unreadDivider: unreadDivider ?? this.unreadDivider,
      todayLabel: todayLabel ?? this.todayLabel,
      yesterdayLabel: yesterdayLabel ?? this.yesterdayLabel,
      statusSending: statusSending ?? this.statusSending,
      statusSent: statusSent ?? this.statusSent,
      statusDelivered: statusDelivered ?? this.statusDelivered,
      statusRead: statusRead ?? this.statusRead,
      statusFailed: statusFailed ?? this.statusFailed,
      unknownMessage: unknownMessage ?? this.unknownMessage,
      youLabel: youLabel ?? this.youLabel,
      composerShortcutHint: composerShortcutHint ?? this.composerShortcutHint,
      dismissLabel: dismissLabel ?? this.dismissLabel,
    );
  }
}
