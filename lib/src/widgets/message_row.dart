import 'package:material_ui/material_ui.dart';

import '../config/chat_builders.dart';
import '../config/chat_strings.dart';
import '../config/date_grouping.dart';
import '../controller/chat_controller.dart';
import '../models/chat_message.dart';
import 'date_separator.dart';
import 'message_bubble.dart';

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
          final viewContext = ChatMessageViewContext(
            isMine: isMine,
            isFirstInGroup: groupPosition.isFirstInGroup,
            isLastInGroup: groupPosition.isLastInGroup,
            showAvatar: !isMine && groupPosition.isLastInGroup,
            showTimestamp: groupPosition.isLastInGroup,
            onRetry: onRetry == null ? null : () => onRetry!(message),
          );

          final bubble = MessageBubble(
            message: message,
            viewContext: viewContext,
            strings: strings,
            messageBuilders: messageBuilders,
            unknownMessageBuilder: unknownMessageBuilder,
            avatarBuilder: avatarBuilder,
            bubbleBuilder: bubbleBuilder,
            timeFormatter: timeFormatter,
            onError: onError,
          );

          if (!groupPosition.showDateSeparator && !showUnreadDivider) {
            return bubble;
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
              bubble,
            ],
          );
        },
      ),
    );
  }
}
