import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../config/chat_builders.dart';
import '../config/chat_strings.dart';
import '../config/date_grouping.dart';
import '../controller/chat_controller.dart';
import '../models/chat_message.dart';
import '../models/chat_message_action.dart';
import '../models/chat_message_status.dart';
import 'date_separator.dart';
import 'message_action_trigger.dart';
import 'message_bubble.dart';
import 'swipe_to_reply.dart';

/// Subscribes to a single message's [ValueListenable] so status or content
/// updates rebuild only this row rather than the entire chat list.
class MessageRow extends StatelessWidget {
  /// Creates a row bound to [messageId] inside [controller].
  const MessageRow({
    super.key,
    required this.controller,
    required this.messageId,
    required this.currentUserId,
    required this.groupPosition,
    required this.strings,
    this.showUnreadDivider = false,
    this.unreadDividerBuilder,
    this.enableSwipeToReply = true,
    this.onReplyRequested,
    this.onQuoteTap,
    this.actionsFor,
    this.onOpenActions,
    this.onExecuteAction,
    this.isHighlightedListenable,
    this.isQuoteLoadingListenable,
    this.isQuoteUnavailableListenable,
    this.messageBuilders = const <Type, ChatMessageContentBuilder>{},
    this.unknownMessageBuilder,
    this.avatarBuilder,
    this.bubbleBuilder,
    this.dateSeparatorBuilder,
    this.dateFormatter,
    this.timeFormatter,
    this.onRetry,
    this.onError,
  });

  /// Controller owning the message data and per-item notifier.
  final ChatController controller;

  /// Stable unique ID of the message rendered by this row.
  final String messageId;

  /// Current authenticated user's ID used to align outgoing bubbles.
  final String currentUserId;

  /// Precomputed date separator and group boundary information.
  final MessageGroupPosition groupPosition;

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Whether to render the unread divider immediately above this message.
  final bool showUnreadDivider;

  /// Optional custom unread divider widget builder.
  final WidgetBuilder? unreadDividerBuilder;

  /// Whether swipe-to-reply is enabled for eligible rows.
  final bool enableSwipeToReply;

  /// Called when the user triggers a reply gesture on this message.
  final ValueChanged<ChatMessage>? onReplyRequested;

  /// Called when the user taps a quoted reply reference inside this message.
  final ValueChanged<String>? onQuoteTap;

  /// Optional resolver returning available actions for a message.
  final List<ChatMessageAction> Function(ChatMessage message)? actionsFor;

  /// Called to open the live action sheet/menu for a message.
  final ValueChanged<ChatMessage>? onOpenActions;

  /// Called when a screen-reader user invokes a custom action directly.
  final void Function(ChatMessage message, ChatMessageAction action)?
  onExecuteAction;

  /// Optional per-row highlight signal for jump-to-original feedback.
  final ValueListenable<bool>? isHighlightedListenable;

  /// Optional per-quote loading signal while fetching an unloaded original.
  final ValueListenable<bool>? isQuoteLoadingListenable;

  /// Optional per-quote unavailable signal when an original cannot be fetched.
  final ValueListenable<bool>? isQuoteUnavailableListenable;

  /// Type-keyed custom content builders for host-defined message types.
  final Map<Type, ChatMessageContentBuilder> messageBuilders;

  /// Optional fallback builder for unregistered custom message types.
  final ChatMessageContentBuilder? unknownMessageBuilder;

  /// Optional avatar builder override.
  final ChatAvatarBuilder? avatarBuilder;

  /// Optional bubble chrome builder override.
  final ChatBubbleBuilder? bubbleBuilder;

  /// Optional date separator builder override.
  final ChatDateSeparatorBuilder? dateSeparatorBuilder;

  /// Optional date label formatter.
  final ChatDateFormatter? dateFormatter;

  /// Optional timestamp formatter.
  final ChatTimeFormatter? timeFormatter;

  /// Optional retry handler invoked for a failed message.
  final ValueChanged<ChatMessage>? onRetry;

  /// Optional error callback for custom builder errors.
  final ChatErrorCallback? onError;

  static bool _canReplyTo(ChatMessage message) {
    if (message.isDeleted || message is SystemChatMessage) return false;
    return message.status == ChatMessageStatus.sent ||
        message.status == ChatMessageStatus.delivered ||
        message.status == ChatMessageStatus.read;
  }

  @override
  Widget build(BuildContext context) {
    final listenable = controller.listenableFor(messageId);
    if (listenable == null) {
      return const SizedBox.shrink();
    }

    return RepaintBoundary(
      child: ValueListenableBuilder<ChatMessage>(
        valueListenable: listenable,
        builder: (context, message, _) {
          final isMine = message.sender.id == currentUserId;
          final replyRef = message.replyTo;
          final replyOriginal = replyRef != null
              ? controller.listenableFor(replyRef.messageId)
              : null;

          Widget buildBubble({
            required bool isHighlighted,
            required bool isQuoteLoading,
            required bool isQuoteUnavailable,
          }) {
            final viewContext = ChatMessageViewContext(
              isMine: isMine,
              isFirstInGroup: groupPosition.isFirstInGroup,
              isLastInGroup: groupPosition.isLastInGroup,
              showAvatar: !isMine && groupPosition.isLastInGroup,
              showTimestamp: groupPosition.isLastInGroup,
              onRetry: onRetry == null ? null : () => onRetry!(message),
              onQuoteTap: replyRef == null || onQuoteTap == null
                  ? null
                  : () => onQuoteTap!(replyRef.messageId),
              isHighlighted: isHighlighted,
            );

            final bubble = MessageBubble(
              message: message,
              viewContext: viewContext,
              strings: strings,
              replyOriginalListenable: replyOriginal,
              isQuoteLoading: isQuoteLoading,
              isQuoteUnavailable: isQuoteUnavailable,
              messageBuilders: messageBuilders,
              unknownMessageBuilder: unknownMessageBuilder,
              avatarBuilder: avatarBuilder,
              bubbleBuilder: bubbleBuilder,
              timeFormatter: timeFormatter,
              onError: onError,
            );

            final actions =
                actionsFor?.call(message) ?? const <ChatMessageAction>[];
            final actionWrapped =
                actions.isEmpty ||
                    onOpenActions == null ||
                    onExecuteAction == null
                ? bubble
                : MessageActionTrigger(
                    isMine: isMine,
                    actions: actions,
                    strings: strings,
                    onOpenActions: () => onOpenActions!(message),
                    onCustomSemanticsAction: (action) =>
                        onExecuteAction!(message, action),
                    child: bubble,
                  );

            final swipeEnabled =
                enableSwipeToReply &&
                onReplyRequested != null &&
                _canReplyTo(message);
            if (!swipeEnabled) {
              return actionWrapped;
            }
            return SwipeToReply(
              enabled: true,
              onReply: () => onReplyRequested!(message),
              child: actionWrapped,
            );
          }

          Widget wrapWithQuoteState(bool isHighlighted) {
            final loadingListenable = isQuoteLoadingListenable;
            final unavailableListenable = isQuoteUnavailableListenable;
            if (loadingListenable == null && unavailableListenable == null) {
              return buildBubble(
                isHighlighted: isHighlighted,
                isQuoteLoading: false,
                isQuoteUnavailable: false,
              );
            }
            if (loadingListenable == null) {
              return ValueListenableBuilder<bool>(
                valueListenable: unavailableListenable!,
                builder: (context, isUnavailable, _) => buildBubble(
                  isHighlighted: isHighlighted,
                  isQuoteLoading: false,
                  isQuoteUnavailable: isUnavailable,
                ),
              );
            }
            return ValueListenableBuilder<bool>(
              valueListenable: loadingListenable,
              builder: (context, isLoading, _) {
                if (unavailableListenable == null) {
                  return buildBubble(
                    isHighlighted: isHighlighted,
                    isQuoteLoading: isLoading,
                    isQuoteUnavailable: false,
                  );
                }
                return ValueListenableBuilder<bool>(
                  valueListenable: unavailableListenable,
                  builder: (context, isUnavailable, _) {
                    return buildBubble(
                      isHighlighted: isHighlighted,
                      isQuoteLoading: isLoading,
                      isQuoteUnavailable: isUnavailable,
                    );
                  },
                );
              },
            );
          }

          final highlightListenable = isHighlightedListenable;
          final bubbleWidget = highlightListenable == null
              ? wrapWithQuoteState(false)
              : ValueListenableBuilder<bool>(
                  valueListenable: highlightListenable,
                  builder: (context, highlighted, _) =>
                      wrapWithQuoteState(highlighted),
                );

          if (!groupPosition.showDateSeparator && !showUnreadDivider) {
            return bubbleWidget;
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (groupPosition.showDateSeparator)
                dateSeparatorBuilder != null
                    ? dateSeparatorBuilder!(context, message.createdAt)
                    : DateSeparator(
                        date: message.createdAt,
                        strings: strings,
                        customLabel: dateFormatter?.call(
                          context,
                          message.createdAt,
                        ),
                      ),
              if (showUnreadDivider && unreadDividerBuilder != null)
                unreadDividerBuilder!(context),
              bubbleWidget,
            ],
          );
        },
      ),
    );
  }
}
