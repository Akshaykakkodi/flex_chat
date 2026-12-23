import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../models/chat_failure.dart';
import '../models/chat_message_status.dart';

/// Displays message delivery status using both an icon and a readable label
/// (never color alone), plus a 48 dp retry button when [status] is `failed`.
class MessageStatusIndicator extends StatelessWidget {
  /// Creates a delivery status indicator.
  const MessageStatusIndicator({
    super.key,
    required this.status,
    required this.strings,
    this.failure,
    this.onRetry,
    this.timestampWidget,
  });

  /// Current message delivery status.
  final ChatMessageStatus status;

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Optional safe user-facing failure reason when [status] is `failed`.
  final ChatFailure? failure;

  /// Optional callback invoked when the user taps Retry on a failed message.
  final VoidCallback? onRetry;

  /// Optional formatted timestamp displayed alongside the failed status line
  /// so the Retry button stays cleanly aligned beneath it.
  final Widget? timestampWidget;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final (icon, label, color) = _descriptor(status, theme, strings);

    final labelStyle = (theme.metaTextStyle ?? textTheme.labelSmall)?.copyWith(
      color: color,
      fontWeight: status == ChatMessageStatus.failed
          ? FontWeight.w600
          : FontWeight.w500,
    );

    final statusChip = Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(child: Text(label, style: labelStyle)),
        ],
      ),
    );

    if (status != ChatMessageStatus.failed) {
      return statusChip;
    }

    final failureText = failure?.message;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: <Widget>[
        Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 2,
          children: <Widget>[
            ?timestampWidget,
            statusChip,
            if (failureText != null && failureText.isNotEmpty)
              Text(
                failureText,
                style: labelStyle?.copyWith(fontWeight: FontWeight.w400),
                textAlign: TextAlign.end,
              ),
          ],
        ),
        if (onRetry != null)
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Semantics(
              container: true,
              button: true,
              label: strings.retryMessageLabel,
              child: TextButton.icon(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: theme.statusFailedColor,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                ),
                icon: const Icon(Icons.refresh, size: 18),
                label: ExcludeSemantics(child: Text(strings.retryLabel)),
              ),
            ),
          ),
      ],
    );
  }

  static (IconData, String, Color) _descriptor(
    ChatMessageStatus status,
    ChatTheme theme,
    ChatStrings strings,
  ) {
    return switch (status) {
      ChatMessageStatus.sending => (
        Icons.schedule,
        strings.statusSending,
        theme.statusSendingColor,
      ),
      ChatMessageStatus.sent => (
        Icons.check,
        strings.statusSent,
        theme.statusSentColor,
      ),
      ChatMessageStatus.delivered => (
        Icons.done_all,
        strings.statusDelivered,
        theme.statusDeliveredColor,
      ),
      ChatMessageStatus.read => (
        Icons.done_all,
        strings.statusRead,
        theme.statusReadColor,
      ),
      ChatMessageStatus.failed => (
        Icons.error_outline,
        strings.statusFailed,
        theme.statusFailedColor,
      ),
    };
  }
}
