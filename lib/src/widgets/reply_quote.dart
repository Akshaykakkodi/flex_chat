import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../models/chat_message.dart';
import '../models/chat_reply_reference.dart';

/// Quoted reply header rendered inside a [MessageBubble].
///
/// When [originalListenable] is non-null (the original message is loaded), the
/// quote reflects its live edited text or deleted state. Otherwise it falls
/// back to the immutable snapshot stored in [reply].
class ReplyQuote extends StatelessWidget {
  /// Creates a tappable reply quote block.
  const ReplyQuote({
    super.key,
    required this.reply,
    required this.isMine,
    required this.strings,
    this.originalListenable,
    this.isLoading = false,
    this.isUnavailable = false,
    this.onTap,
  });

  /// Snapshot reference carried by the replying message.
  final ChatReplyReference reply;

  /// Whether the outer bubble belongs to the current user.
  final bool isMine;

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Optional live listenable when the original message is currently loaded.
  final ValueListenable<ChatMessage>? originalListenable;

  /// Whether `onRequestMessage` is currently fetching the original message.
  final bool isLoading;

  /// Whether jumping to the original failed or confirmed it is unavailable.
  final bool isUnavailable;

  /// Called when the user taps the quote to jump to the original message.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final listenable = originalListenable;
    if (listenable == null) {
      return _buildQuote(context, liveOriginal: null);
    }
    return ValueListenableBuilder<ChatMessage>(
      valueListenable: listenable,
      builder: (context, original, _) =>
          _buildQuote(context, liveOriginal: original),
    );
  }

  Widget _buildQuote(BuildContext context, {ChatMessage? liveOriginal}) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    final isDeleted = liveOriginal?.isDeleted ?? false;
    final isEdited = !isDeleted && (liveOriginal?.isEdited ?? false);
    final senderName = liveOriginal != null
        ? (liveOriginal.sender.displayName ?? liveOriginal.sender.id)
        : reply.senderName;
    final preview = isDeleted
        ? strings.deletedMessage
        : (liveOriginal?.semanticText ?? reply.previewText);

    final bgColor = isMine
        ? Colors.white.withValues(alpha: 0.16)
        : theme.resolvedQuoteBackgroundColor;
    final accentColor = isMine
        ? theme.outgoingTextColor
        : theme.resolvedReplyAccentColor;
    final textColor = isMine
        ? theme.outgoingTextColor
        : theme.resolvedQuoteTextColor;
    final secondaryColor = isMine
        ? theme.outgoingTextColor.withValues(alpha: 0.85)
        : theme.metaTextColor;

    final semanticsLabel = isUnavailable
        ? '${strings.originalUnavailable}: $senderName'
        : isLoading
        ? '${strings.loadingOriginal}: $senderName'
        : '${strings.replyingToLabel} $senderName: $preview';

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        button: onTap != null && !isLoading,
        label: semanticsLabel,
        child: Material(
          color: bgColor,
          borderRadius: BorderRadius.circular(10),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isLoading ? null : onTap,
            child: IntrinsicHeight(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Container(width: 3, color: accentColor),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  senderName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      (theme.metaTextStyle ??
                                              textTheme.labelSmall)
                                          ?.copyWith(
                                            color: accentColor,
                                            fontWeight: FontWeight.w700,
                                          ),
                                ),
                              ),
                              if (isEdited) ...<Widget>[
                                const SizedBox(width: 4),
                                Text(
                                  '(${strings.editedLabel})',
                                  style:
                                      (theme.metaTextStyle ??
                                              textTheme.labelSmall)
                                          ?.copyWith(
                                            color: secondaryColor,
                                            fontStyle: FontStyle.italic,
                                          ),
                                ),
                              ],
                              if (isLoading) ...<Widget>[
                                const SizedBox(width: 6),
                                SizedBox(
                                  width: 11,
                                  height: 11,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 1.6,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isUnavailable
                                ? strings.originalUnavailable
                                : preview,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: (theme.metaTextStyle ?? textTheme.bodySmall)
                                ?.copyWith(
                                  color: (isDeleted || isUnavailable)
                                      ? secondaryColor
                                      : textColor,
                                  fontStyle: (isDeleted || isUnavailable)
                                      ? FontStyle.italic
                                      : FontStyle.normal,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
