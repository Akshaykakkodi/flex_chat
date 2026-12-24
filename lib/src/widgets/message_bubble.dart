import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../config/chat_builders.dart';
import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../models/chat_message.dart';
import '../models/chat_message_status.dart';
import '../models/chat_state.dart';
import '../models/chat_user.dart';
import 'message_status_indicator.dart';
import 'reply_quote.dart';

/// Renders a single chat message row with grouped bubble corners, optional
/// reply quote, avatar, selectable text, timestamp, and accessible delivery
/// status.
class MessageBubble extends StatelessWidget {
  /// Creates a message bubble row.
  const MessageBubble({
    super.key,
    required this.message,
    required this.viewContext,
    required this.strings,
    this.replyOriginalListenable,
    this.isQuoteLoading = false,
    this.isQuoteUnavailable = false,
    this.messageBuilders = const <Type, ChatMessageContentBuilder>{},
    this.unknownMessageBuilder,
    this.avatarBuilder,
    this.bubbleBuilder,
    this.timeFormatter,
    this.onError,
  });

  /// Immutable message data to render.
  final ChatMessage message;

  /// Grouping, ownership, highlight, and callback context for this row.
  final ChatMessageViewContext viewContext;

  /// Localized string table.
  final ChatStrings strings;

  /// Optional live listenable for the message quoted in `message.replyTo`.
  final ValueListenable<ChatMessage>? replyOriginalListenable;

  /// Whether the quoted original message is currently being fetched.
  final bool isQuoteLoading;

  /// Whether the quoted original message is unavailable.
  final bool isQuoteUnavailable;

  /// Type-keyed custom content builders for host-defined `ChatMessage` types.
  final Map<Type, ChatMessageContentBuilder> messageBuilders;

  /// Optional fallback builder for unregistered custom message types.
  final ChatMessageContentBuilder? unknownMessageBuilder;

  /// Optional global avatar builder overriding default initials/image avatar.
  final ChatAvatarBuilder? avatarBuilder;

  /// Optional wrapper replacing the default bubble chrome.
  final ChatBubbleBuilder? bubbleBuilder;

  /// Optional custom timestamp formatter.
  final ChatTimeFormatter? timeFormatter;

  /// Optional error hook called if a custom builder throws during build.
  final ChatErrorCallback? onError;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    if (message is SystemChatMessage) {
      final system = message as SystemChatMessage;
      final style = (theme.systemTextStyle ?? textTheme.labelMedium)?.copyWith(
        color: theme.systemTextColor,
      );
      return Padding(
        padding: EdgeInsets.symmetric(
          horizontal: theme.horizontalPadding + 8,
          vertical: theme.groupSpacing / 2,
        ),
        child: Center(
          child: Semantics(
            label: system.text,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: theme.systemBubbleColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                system.text,
                textAlign: TextAlign.center,
                style: style,
              ),
            ),
          ),
        ),
      );
    }

    final isMine = viewContext.isMine;
    final topSpacing = viewContext.isFirstInGroup
        ? theme.groupSpacing
        : theme.messageSpacing;
    final timeLabel = _formatTime(context, message.createdAt);
    final senderLabel = isMine
        ? strings.youLabel
        : (message.sender.displayName ?? message.sender.id);
    final showMeta =
        viewContext.showTimestamp ||
        (message.isEdited && !message.isDeleted) ||
        (isMine &&
            (message.status == ChatMessageStatus.failed ||
                message.status == ChatMessageStatus.sending));

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxAvailable = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : theme.maxBubbleWidth;
        final avatarReservation = isMine ? 0.0 : (theme.avatarSize + 8);
        final usableWidth = math.max(
          80.0,
          maxAvailable - (theme.horizontalPadding * 2) - avatarReservation,
        );
        final widthFactor = maxAvailable < 520 ? 0.88 : 0.75;
        final maxBubbleWidth = math.min(
          theme.maxBubbleWidth,
          math.max(80.0, usableWidth * widthFactor),
        );

        final content = _buildContent(context, theme, textTheme);
        final bubble = _buildBubbleChrome(context, theme, content);

        final metaStyle = (theme.metaTextStyle ?? textTheme.labelSmall)
            ?.copyWith(color: theme.metaTextColor);

        final semanticsSummary = _buildSemanticsSummary(
          senderLabel: senderLabel,
          timeLabel: timeLabel,
        );

        final row = Padding(
          padding: EdgeInsetsDirectional.only(
            start: theme.horizontalPadding,
            end: theme.horizontalPadding,
            top: topSpacing,
          ),
          child: Row(
            mainAxisAlignment: isMine
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              if (!isMine) ...<Widget>[
                SizedBox(
                  width: theme.avatarSize,
                  height: theme.avatarSize,
                  child: viewContext.showAvatar
                      ? _buildAvatar(context, theme, message.sender)
                      : null,
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: isMine
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: <Widget>[
                    Semantics(
                      label: semanticsSummary,
                      container: true,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                        child: bubble,
                      ),
                    ),
                    if (showMeta)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                          child:
                              isMine &&
                                  message.status == ChatMessageStatus.failed
                              ? MessageStatusIndicator(
                                  status: message.status,
                                  strings: strings,
                                  failure: message.failure,
                                  onRetry: viewContext.onRetry,
                                  timestampWidget:
                                      (viewContext.showTimestamp ||
                                          (message.isEdited &&
                                              !message.isDeleted))
                                      ? Text(
                                          message.isEdited && !message.isDeleted
                                              ? '${viewContext.showTimestamp ? '$timeLabel · ' : ''}${strings.editedLabel}'
                                              : timeLabel,
                                          style: metaStyle,
                                        )
                                      : null,
                                )
                              : Wrap(
                                  alignment: isMine
                                      ? WrapAlignment.end
                                      : WrapAlignment.start,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  runSpacing: 2,
                                  children: <Widget>[
                                    if (message.isEdited && !message.isDeleted)
                                      Text(
                                        strings.editedLabel,
                                        style: metaStyle?.copyWith(
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    if (viewContext.showTimestamp)
                                      Text(timeLabel, style: metaStyle),
                                    if (isMine)
                                      MessageStatusIndicator(
                                        status: message.status,
                                        strings: strings,
                                        failure: message.failure,
                                        onRetry: viewContext.onRetry,
                                      ),
                                  ],
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );

        final disableAnimations = MediaQuery.disableAnimationsOf(context);
        final highlightColor = viewContext.isHighlighted
            ? theme.resolvedHighlightBackgroundColor
            : Colors.transparent;

        if (disableAnimations) {
          return ColoredBox(color: highlightColor, child: row);
        }
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          color: highlightColor,
          child: row,
        );
      },
    );
  }

  Widget _buildBubbleChrome(
    BuildContext context,
    ChatTheme theme,
    Widget content,
  ) {
    if (bubbleBuilder != null) {
      return _safeBuild(
        () => bubbleBuilder!(context, message, viewContext, content),
        fallback: _defaultBubble(theme, content),
      );
    }
    return _defaultBubble(theme, content);
  }

  Widget _defaultBubble(ChatTheme theme, Widget content) {
    final isMine = viewContext.isMine;
    final radius = _bubbleRadius(theme);
    final reply = message.isDeleted ? null : message.replyTo;

    final body = reply == null
        ? content
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ReplyQuote(
                reply: reply,
                isMine: isMine,
                strings: strings,
                originalListenable: replyOriginalListenable,
                isLoading: isQuoteLoading,
                isUnavailable: isQuoteUnavailable,
                onTap: viewContext.onQuoteTap,
              ),
              content,
            ],
          );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isMine ? theme.outgoingBubbleColor : theme.incomingBubbleColor,
        borderRadius: radius,
        border: isMine
            ? null
            : Border.all(color: theme.incomingBubbleBorderColor, width: 1),
      ),
      child: body,
    );
  }

  BorderRadiusDirectional _bubbleRadius(ChatTheme theme) {
    final full = Radius.circular(theme.bubbleRadius);
    final compact = Radius.circular(theme.bubbleCompactRadius);
    final topEdge = viewContext.isFirstInGroup ? full : compact;
    final bottomEdge = viewContext.isLastInGroup ? full : compact;

    if (viewContext.isMine) {
      return BorderRadiusDirectional.only(
        topStart: full,
        bottomStart: full,
        topEnd: topEdge,
        bottomEnd: bottomEdge,
      );
    }
    return BorderRadiusDirectional.only(
      topStart: topEdge,
      bottomStart: bottomEdge,
      topEnd: full,
      bottomEnd: full,
    );
  }

  Widget _buildContent(
    BuildContext context,
    ChatTheme theme,
    TextTheme textTheme,
  ) {
    if (message.isDeleted) {
      final fgColor = viewContext.isMine
          ? theme.outgoingTextColor.withValues(alpha: 0.9)
          : theme.resolvedDeletedTextColor;
      final style = (theme.messageTextStyle ?? textTheme.bodyMedium)?.copyWith(
        color: fgColor,
        fontStyle: FontStyle.italic,
      );
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.block, size: 15, color: fgColor),
          const SizedBox(width: 6),
          Flexible(child: Text(strings.deletedMessage, style: style)),
        ],
      );
    }

    final customBuilder = messageBuilders[message.runtimeType];
    if (customBuilder != null) {
      return _safeBuild(
        () => customBuilder(context, message, viewContext),
        fallback: _unknownFallback(theme, textTheme),
      );
    }

    if (message is TextChatMessage) {
      final textMessage = message as TextChatMessage;
      final fgColor = viewContext.isMine
          ? theme.outgoingTextColor
          : theme.incomingTextColor;
      final style = (theme.messageTextStyle ?? textTheme.bodyLarge)?.copyWith(
        color: fgColor,
        height: 1.38,
      );

      return Text(textMessage.text, style: style);
    }

    if (unknownMessageBuilder != null) {
      return _safeBuild(
        () => unknownMessageBuilder!(context, message, viewContext),
        fallback: _unknownFallback(theme, textTheme),
      );
    }

    return _unknownFallback(theme, textTheme);
  }

  Widget _unknownFallback(ChatTheme theme, TextTheme textTheme) {
    final fgColor = viewContext.isMine
        ? theme.outgoingTextColor
        : theme.incomingTextColor;
    final style = (theme.messageTextStyle ?? textTheme.bodyMedium)?.copyWith(
      color: fgColor,
      fontStyle: FontStyle.italic,
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(Icons.info_outline, size: 16, color: fgColor),
        const SizedBox(width: 6),
        Flexible(child: Text(strings.unknownMessage, style: style)),
      ],
    );
  }

  Widget _buildAvatar(BuildContext context, ChatTheme theme, ChatUser user) {
    final userAvatarBuilder = user.avatarBuilder;
    if (userAvatarBuilder != null) {
      return _safeBuild(
        () => userAvatarBuilder(context),
        fallback: _initialsAvatar(theme, user),
      );
    }
    final globalAvatarBuilder = avatarBuilder;
    if (globalAvatarBuilder != null) {
      return _safeBuild(
        () => globalAvatarBuilder(context, user),
        fallback: _initialsAvatar(theme, user),
      );
    }

    final url = user.avatarUrl;
    if (url != null && url.isNotEmpty) {
      return ExcludeSemantics(
        child: ClipOval(
          child: Image.network(
            url,
            width: theme.avatarSize,
            height: theme.avatarSize,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _initialsAvatar(theme, user),
          ),
        ),
      );
    }

    return _initialsAvatar(theme, user);
  }

  Widget _initialsAvatar(ChatTheme theme, ChatUser user) {
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: theme.avatarSize / 2,
        backgroundColor: theme.avatarBackgroundColor,
        foregroundColor: theme.avatarForegroundColor,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Text(
              user.initials,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }

  Widget _safeBuild(Widget Function() build, {required Widget fallback}) {
    try {
      return build();
    } catch (error, stackTrace) {
      onError?.call(error, stackTrace, ChatErrorSource.builder);
      return fallback;
    }
  }

  String _formatTime(BuildContext context, DateTime dt) {
    if (timeFormatter != null) {
      return timeFormatter!(context, dt);
    }
    final local = dt.toLocal();
    final use24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    final minute = local.minute.toString().padLeft(2, '0');
    if (use24Hour) {
      final hour = local.hour.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    final period = local.hour >= 12 ? 'PM' : 'AM';
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    return '$hour12:$minute $period';
  }

  String _buildSemanticsSummary({
    required String senderLabel,
    required String timeLabel,
  }) {
    final buffer = StringBuffer(senderLabel);
    if (message.isDeleted) {
      buffer.write(': ${strings.deletedMessage}');
    } else {
      final body = message.semanticText;
      if (body != null && body.isNotEmpty) {
        buffer.write(': $body');
      }
    }
    buffer.write(', $timeLabel');
    if (message.isEdited && !message.isDeleted) {
      buffer.write(', ${strings.editedLabel}');
    }
    if (viewContext.isMine) {
      final statusLabel = switch (message.status) {
        ChatMessageStatus.sending => strings.statusSending,
        ChatMessageStatus.sent => strings.statusSent,
        ChatMessageStatus.delivered => strings.statusDelivered,
        ChatMessageStatus.read => strings.statusRead,
        ChatMessageStatus.failed => strings.statusFailed,
      };
      buffer.write(', $statusLabel');
    }
    return buffer.toString();
  }
}
