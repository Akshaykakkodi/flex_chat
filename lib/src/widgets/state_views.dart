import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../models/chat_failure.dart';

/// Centered loading indicator shown while initial messages are fetched.
class ChatLoadingView extends StatelessWidget {
  /// Creates a loading state view.
  const ChatLoadingView({super.key, required this.strings});

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          label: strings.loadingLabel,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(color: theme.outgoingBubbleColor),
              const SizedBox(height: 16),
              Text(
                strings.loadingLabel,
                textAlign: TextAlign.center,
                style: (theme.metaTextStyle ?? textTheme.bodyMedium)?.copyWith(
                  color: theme.metaTextColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centered empty state shown when a loaded conversation has no messages.
class ChatEmptyView extends StatelessWidget {
  /// Creates an empty state view.
  const ChatEmptyView({super.key, required this.strings});

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 40,
              color: theme.metaTextColor,
            ),
            const SizedBox(height: 12),
            Text(
              strings.emptyTitle,
              textAlign: TextAlign.center,
              style: textTheme.titleMedium?.copyWith(
                color: theme.incomingTextColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              strings.emptySubtitle,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: theme.metaTextColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered safe error state shown when loading the conversation fails.
class ChatErrorView extends StatelessWidget {
  /// Creates an error state view.
  const ChatErrorView({
    super.key,
    required this.strings,
    this.failure,
    this.onReload,
  });

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Optional safe user-facing failure details.
  final ChatFailure? failure;

  /// Optional retry callback invoked when the user taps Retry.
  final VoidCallback? onReload;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final detail = (failure?.message.isNotEmpty ?? false)
        ? failure!.message
        : strings.errorSubtitle;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.cloud_off_rounded,
                size: 40,
                color: theme.statusFailedColor,
              ),
              const SizedBox(height: 12),
              Text(
                strings.errorTitle,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: theme.incomingTextColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: theme.metaTextColor,
                ),
              ),
              if (onReload != null) ...<Widget>[
                const SizedBox(height: 16),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: FilledButton.icon(
                    onPressed: onReload,
                    style: FilledButton.styleFrom(
                      backgroundColor: theme.outgoingBubbleColor,
                      foregroundColor: theme.outgoingTextColor,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: Text(strings.retryLabel),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Top banner informing the user that the host reports an offline connection.
class ChatOfflineBanner extends StatelessWidget {
  /// Creates an offline indicator banner.
  const ChatOfflineBanner({super.key, required this.strings});

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: theme.offlineBannerBackgroundColor,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: <Widget>[
              Icon(
                Icons.wifi_off_rounded,
                size: 18,
                color: theme.offlineBannerTextColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.offlineBanner,
                  style: textTheme.labelMedium?.copyWith(
                    color: theme.offlineBannerTextColor,
                    fontWeight: FontWeight.w600,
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
