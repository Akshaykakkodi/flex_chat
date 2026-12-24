import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';

/// Banner shown directly above the composer while replying to or editing a
/// message, featuring an accent stripe, preview text, and a 48 dp cancel button.
class ReplyPreviewBar extends StatelessWidget {
  /// Creates a composer preview banner.
  const ReplyPreviewBar({
    super.key,
    required this.title,
    required this.previewText,
    required this.icon,
    required this.strings,
    required this.onCancel,
  });

  /// Heading label such as `"Replying to Alice"` or `"Editing message"`.
  final String title;

  /// Truncated snippet of the referenced message.
  final String previewText;

  /// Leading semantic icon distinguishing reply vs edit modes.
  final IconData icon;

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Invoked when the user dismisses reply or edit mode.
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accent = theme.resolvedReplyAccentColor;

    return Semantics(
      container: true,
      label: '$title: $previewText',
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: theme.resolvedQuoteBackgroundColor,
          borderRadius: BorderRadius.circular(12),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(width: 4, color: accent),
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Icon(icon, size: 18, color: accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: (theme.metaTextStyle ?? textTheme.labelMedium)
                            ?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      if (previewText.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          previewText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: (theme.metaTextStyle ?? textTheme.bodySmall)
                              ?.copyWith(color: theme.resolvedQuoteTextColor),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  tooltip: strings.cancelLabel,
                  onPressed: onCancel,
                  icon: Icon(
                    Icons.close,
                    size: 18,
                    color: theme.resolvedQuoteTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
