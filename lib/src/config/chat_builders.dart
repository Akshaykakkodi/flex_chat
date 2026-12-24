import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/chat_draft.dart';
import '../models/chat_failure.dart';
import '../models/chat_message.dart';
import '../models/chat_state.dart';
import '../models/chat_user.dart';

/// Contextual rendering metadata supplied to message and bubble builders.
@immutable
class ChatMessageViewContext {
  /// Creates rendering context for a single message row.
  const ChatMessageViewContext({
    required this.isMine,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    required this.showAvatar,
    required this.showTimestamp,
    required this.onRetry,
    this.onQuoteTap,
    this.isHighlighted = false,
  });

  /// Whether the message was sent by `ChatView.currentUserId`.
  final bool isMine;

  /// Whether this message starts a new sender group.
  final bool isFirstInGroup;

  /// Whether this message ends a sender group.
  final bool isLastInGroup;

  /// Whether an avatar should be rendered beside this row.
  final bool showAvatar;

  /// Whether the timestamp should be shown beneath this row.
  final bool showTimestamp;

  /// Retry callback bound to this message when its status is `failed`.
  final VoidCallback? onRetry;

  /// Called when the user taps this message's quoted reply reference.
  final VoidCallback? onQuoteTap;

  /// Whether this message is temporarily highlighted after a jump-to-original.
  final bool isHighlighted;
}

/// Builds the inner content of a [ChatMessage] bubble.
///
/// Register custom message subclasses in `ChatView.messageBuilders` to extend
/// `flex_chat` without editing core widgets.
typedef ChatMessageContentBuilder = Widget Function(
  BuildContext context,
  ChatMessage message,
  ChatMessageViewContext viewContext,
);

/// Builds the outer bubble container wrapping [child] content.
typedef ChatBubbleBuilder = Widget Function(
  BuildContext context,
  ChatMessage message,
  ChatMessageViewContext viewContext,
  Widget child,
);

/// Builds an avatar widget for [user].
typedef ChatAvatarBuilder = Widget Function(
  BuildContext context,
  ChatUser user,
);

/// Builds a date separator widget for [date].
typedef ChatDateSeparatorBuilder = Widget Function(
  BuildContext context,
  DateTime date,
);

/// Builds a custom error state view with an optional [onReload] callback.
typedef ChatErrorStateBuilder = Widget Function(
  BuildContext context,
  ChatFailure? failure,
  VoidCallback? onReload,
);

/// Builds a custom composer widget.
typedef ChatComposerBuilder = Widget Function(
  BuildContext context,
  FutureOr<void> Function(ChatDraft draft)? onSend,
  bool enabled,
);

/// Reports exceptions caught inside host callbacks or custom builders.
typedef ChatErrorCallback = void Function(
  Object error,
  StackTrace stackTrace,
  ChatErrorSource source,
);

/// Formats a message timestamp for display.
typedef ChatTimeFormatter = String Function(BuildContext context, DateTime dt);

/// Formats a calendar date separator label for display.
typedef ChatDateFormatter = String Function(BuildContext context, DateTime dt);
