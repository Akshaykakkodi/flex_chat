import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../models/chat_failure.dart';

/// Header displayed at the oldest edge of the chat list during pagination or
/// when loading an older page fails (keeping existing messages intact).
class LoadOlderHeader extends StatelessWidget {
  /// Creates a pagination header.
  const LoadOlderHeader({
    super.key,
    required this.isLoading,
    required this.strings,
    this.error,
    this.onRetry,
  });

  /// Whether an older-page request is currently in flight.
  final bool isLoading;

  /// Safe failure shown inline when the last pagination request failed.
  final ChatFailure? error;

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Callback invoked when the user taps Retry after a failed page load.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (!isLoading && error == null) {
      return const SizedBox.shrink();
    }

    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    if (isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        child: Center(
          child: Semantics(
            liveRegion: true,
            label: strings.loadOlderLabel,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.metaTextColor,
                  ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    strings.loadOlderLabel,
                    style: (theme.metaTextStyle ?? textTheme.labelMedium)
                        ?.copyWith(color: theme.metaTextColor),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final message = (error?.message.isNotEmpty ?? false)
        ? error!.message
        : strings.loadOlderError;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Center(
        child: Semantics(
          liveRegion: true,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              Icon(
                Icons.error_outline,
                size: 18,
                color: theme.statusFailedColor,
              ),
              Text(
                message,
                textAlign: TextAlign.center,
                style: (theme.metaTextStyle ?? textTheme.bodySmall)?.copyWith(
                  color: theme.statusFailedColor,
                ),
              ),
              if (onRetry != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: TextButton.icon(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: theme.statusFailedColor,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(strings.retryLabel),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
