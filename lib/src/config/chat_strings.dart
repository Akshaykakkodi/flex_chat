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
    this.replyLabel = 'Reply',
    this.copyLabel = 'Copy',
    this.editLabel = 'Edit',
    this.deleteLabel = 'Delete',
    this.editedLabel = 'Edited',
    this.deletedMessage = 'This message was deleted',
    this.replyingToLabel = 'Replying to',
    this.editingLabel = 'Editing message',
    this.cancelLabel = 'Cancel',
    this.deleteConfirmTitle = 'Delete message?',
    this.deleteConfirmMessage =
        'This message will be replaced with a deleted notice.',
    this.originalUnavailable = 'Original message unavailable',
    this.loadingOriginal = 'Loading original message…',
    this.copiedLabel = 'Message copied',
    this.editError = 'Could not edit message. Please try again.',
    this.deleteError = 'Could not delete message. Please try again.',
    this.messageActionsLabel = 'Message actions',
    this.saveEditLabel = 'Save edit',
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

  /// Label for the Reply action and swipe hint.
  final String replyLabel;

  /// Label for the Copy message action.
  final String copyLabel;

  /// Label for the Edit message action.
  final String editLabel;

  /// Label for the Delete message action and confirm button.
  final String deleteLabel;

  /// Subtle indicator shown beside edited messages.
  final String editedLabel;

  /// Placeholder text shown in place of deleted messages.
  final String deletedMessage;

  /// Header prefix shown above the composer when replying.
  final String replyingToLabel;

  /// Header shown above the composer when editing a message.
  final String editingLabel;

  /// Label and tooltip for cancelling reply, edit, or delete confirmation.
  final String cancelLabel;

  /// Title shown in the delete confirmation dialog.
  final String deleteConfirmTitle;

  /// Body copy shown in the delete confirmation dialog.
  final String deleteConfirmMessage;

  /// Safe message shown when a quoted original message cannot be loaded.
  final String originalUnavailable;

  /// Label shown while fetching an unloaded quoted original message.
  final String loadingOriginal;

  /// Safe confirmation announced after copying message text.
  final String copiedLabel;

  /// Safe message shown when `onEdit` throws or rejects.
  final String editError;

  /// Safe message shown when `onDelete` throws or rejects.
  final String deleteError;

  /// Tooltip and screen-reader label for opening message actions.
  final String messageActionsLabel;

  /// Tooltip and screen-reader label for saving an edited message.
  final String saveEditLabel;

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
    String? replyLabel,
    String? copyLabel,
    String? editLabel,
    String? deleteLabel,
    String? editedLabel,
    String? deletedMessage,
    String? replyingToLabel,
    String? editingLabel,
    String? cancelLabel,
    String? deleteConfirmTitle,
    String? deleteConfirmMessage,
    String? originalUnavailable,
    String? loadingOriginal,
    String? copiedLabel,
    String? editError,
    String? deleteError,
    String? messageActionsLabel,
    String? saveEditLabel,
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
      replyLabel: replyLabel ?? this.replyLabel,
      copyLabel: copyLabel ?? this.copyLabel,
      editLabel: editLabel ?? this.editLabel,
      deleteLabel: deleteLabel ?? this.deleteLabel,
      editedLabel: editedLabel ?? this.editedLabel,
      deletedMessage: deletedMessage ?? this.deletedMessage,
      replyingToLabel: replyingToLabel ?? this.replyingToLabel,
      editingLabel: editingLabel ?? this.editingLabel,
      cancelLabel: cancelLabel ?? this.cancelLabel,
      deleteConfirmTitle: deleteConfirmTitle ?? this.deleteConfirmTitle,
      deleteConfirmMessage: deleteConfirmMessage ?? this.deleteConfirmMessage,
      originalUnavailable: originalUnavailable ?? this.originalUnavailable,
      loadingOriginal: loadingOriginal ?? this.loadingOriginal,
      copiedLabel: copiedLabel ?? this.copiedLabel,
      editError: editError ?? this.editError,
      deleteError: deleteError ?? this.deleteError,
      messageActionsLabel: messageActionsLabel ?? this.messageActionsLabel,
      saveEditLabel: saveEditLabel ?? this.saveEditLabel,
    );
  }
}
