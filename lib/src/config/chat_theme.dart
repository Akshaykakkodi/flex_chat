import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

/// Theme configuration for `ChatView`, integrated with Flutter's
/// [ThemeExtension] mechanism.
///
/// Provide it in `ThemeData.extensions` or directly via `ChatView.theme`.
/// Use [ChatTheme.light] and [ChatTheme.dark] for accessible defaults.
@immutable
class ChatTheme extends ThemeExtension<ChatTheme> {
  /// Creates a [ChatTheme] with explicit visual tokens.
  const ChatTheme({
    required this.backgroundColor,
    required this.outgoingBubbleColor,
    required this.outgoingTextColor,
    required this.incomingBubbleColor,
    required this.incomingTextColor,
    required this.incomingBubbleBorderColor,
    required this.systemBubbleColor,
    required this.systemTextColor,
    required this.metaTextColor,
    required this.statusSendingColor,
    required this.statusSentColor,
    required this.statusDeliveredColor,
    required this.statusReadColor,
    required this.statusFailedColor,
    required this.dateSeparatorBackgroundColor,
    required this.dateSeparatorTextColor,
    required this.unreadDividerColor,
    required this.unreadDividerTextColor,
    required this.offlineBannerBackgroundColor,
    required this.offlineBannerTextColor,
    required this.composerBackgroundColor,
    required this.composerSurfaceColor,
    required this.composerBorderColor,
    required this.composerFocusBorderColor,
    required this.composerTextColor,
    required this.composerHintColor,
    required this.sendButtonBackgroundColor,
    required this.sendButtonForegroundColor,
    required this.jumpButtonBackgroundColor,
    required this.jumpButtonForegroundColor,
    required this.avatarBackgroundColor,
    required this.avatarForegroundColor,
    this.bubbleRadius = 18.0,
    this.bubbleCompactRadius = 6.0,
    this.maxBubbleWidth = 560.0,
    this.maxContentWidth = 920.0,
    this.avatarSize = 32.0,
    this.horizontalPadding = 12.0,
    this.messageSpacing = 2.0,
    this.groupSpacing = 12.0,
    this.messageTextStyle,
    this.metaTextStyle,
    this.dateTextStyle,
    this.systemTextStyle,
    this.replyAccentColor,
    this.quoteBackgroundColor,
    this.quoteTextColor,
    this.highlightBackgroundColor,
    this.destructiveActionColor,
    this.deletedTextColor,
  });

  /// High-contrast light theme meeting WCAG AA contrast ratios.
  factory ChatTheme.light() {
    return const ChatTheme(
      backgroundColor: Color(0xFFF6F7F9),
      outgoingBubbleColor: Color(0xFF1557B0),
      outgoingTextColor: Color(0xFFFFFFFF),
      incomingBubbleColor: Color(0xFFFFFFFF),
      incomingTextColor: Color(0xFF1A1D21),
      incomingBubbleBorderColor: Color(0xFFDDE2E8),
      systemBubbleColor: Color(0xFFE7ECF2),
      systemTextColor: Color(0xFF334155),
      metaTextColor: Color(0xFF4A5568),
      statusSendingColor: Color(0xFF4A5568),
      statusSentColor: Color(0xFF4A5568),
      statusDeliveredColor: Color(0xFF4A5568),
      statusReadColor: Color(0xFF1557B0),
      statusFailedColor: Color(0xFFB42318),
      dateSeparatorBackgroundColor: Color(0xFFE4E9F0),
      dateSeparatorTextColor: Color(0xFF334155),
      unreadDividerColor: Color(0xFF1557B0),
      unreadDividerTextColor: Color(0xFF1557B0),
      offlineBannerBackgroundColor: Color(0xFFFEF0C7),
      offlineBannerTextColor: Color(0xFF7A2E0E),
      composerBackgroundColor: Color(0xFFFFFFFF),
      composerSurfaceColor: Color(0xFFF3F5F8),
      composerBorderColor: Color(0xFFCBD5E1),
      composerFocusBorderColor: Color(0xFF1557B0),
      composerTextColor: Color(0xFF1A1D21),
      composerHintColor: Color(0xFF52606D),
      sendButtonBackgroundColor: Color(0xFF1557B0),
      sendButtonForegroundColor: Color(0xFFFFFFFF),
      jumpButtonBackgroundColor: Color(0xFFFFFFFF),
      jumpButtonForegroundColor: Color(0xFF1557B0),
      avatarBackgroundColor: Color(0xFFDCE6F5),
      avatarForegroundColor: Color(0xFF123C73),
      replyAccentColor: Color(0xFF1557B0),
      quoteBackgroundColor: Color(0xFFEBF0F7),
      quoteTextColor: Color(0xFF1E293B),
      highlightBackgroundColor: Color(0x331557B0),
      destructiveActionColor: Color(0xFFB42318),
      deletedTextColor: Color(0xFF4A5568),
    );
  }

  /// High-contrast dark theme meeting WCAG AA contrast ratios.
  factory ChatTheme.dark() {
    return const ChatTheme(
      backgroundColor: Color(0xFF0F1419),
      outgoingBubbleColor: Color(0xFF1D4ED8),
      outgoingTextColor: Color(0xFFFFFFFF),
      incomingBubbleColor: Color(0xFF1E252E),
      incomingTextColor: Color(0xFFF1F5F9),
      incomingBubbleBorderColor: Color(0xFF2E3845),
      systemBubbleColor: Color(0xFF1E252E),
      systemTextColor: Color(0xFFCBD5E1),
      metaTextColor: Color(0xFFA3B1C2),
      statusSendingColor: Color(0xFFA3B1C2),
      statusSentColor: Color(0xFFA3B1C2),
      statusDeliveredColor: Color(0xFFA3B1C2),
      statusReadColor: Color(0xFF7BB3FF),
      statusFailedColor: Color(0xFFFDA29B),
      dateSeparatorBackgroundColor: Color(0xFF1E252E),
      dateSeparatorTextColor: Color(0xFFCBD5E1),
      unreadDividerColor: Color(0xFF7BB3FF),
      unreadDividerTextColor: Color(0xFF7BB3FF),
      offlineBannerBackgroundColor: Color(0xFF4E2A0B),
      offlineBannerTextColor: Color(0xFFFDE68A),
      composerBackgroundColor: Color(0xFF161C24),
      composerSurfaceColor: Color(0xFF1E252E),
      composerBorderColor: Color(0xFF394656),
      composerFocusBorderColor: Color(0xFF7BB3FF),
      composerTextColor: Color(0xFFF1F5F9),
      composerHintColor: Color(0xFF9FB0C3),
      sendButtonBackgroundColor: Color(0xFF3B82F6),
      sendButtonForegroundColor: Color(0xFFFFFFFF),
      jumpButtonBackgroundColor: Color(0xFF1E252E),
      jumpButtonForegroundColor: Color(0xFF7BB3FF),
      avatarBackgroundColor: Color(0xFF263547),
      avatarForegroundColor: Color(0xFFBFDBFE),
      replyAccentColor: Color(0xFF7BB3FF),
      quoteBackgroundColor: Color(0xFF263140),
      quoteTextColor: Color(0xFFE2E8F0),
      highlightBackgroundColor: Color(0x407BB3FF),
      destructiveActionColor: Color(0xFFFDA29B),
      deletedTextColor: Color(0xFFA3B1C2),
    );
  }

  /// Resolves the active [ChatTheme] from [context], falling back to
  /// [ChatTheme.light] or [ChatTheme.dark] based on `Theme.of(context).brightness`.
  static ChatTheme of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<ChatTheme>() ??
        (theme.brightness == Brightness.dark
            ? ChatTheme.dark()
            : ChatTheme.light());
  }

  /// Background color behind the message list.
  final Color backgroundColor;

  /// Background color of outgoing bubbles.
  final Color outgoingBubbleColor;

  /// Foreground text color inside outgoing bubbles.
  final Color outgoingTextColor;

  /// Background color of incoming bubbles.
  final Color incomingBubbleColor;

  /// Foreground text color inside incoming bubbles.
  final Color incomingTextColor;

  /// Subtle border color around incoming bubbles.
  final Color incomingBubbleBorderColor;

  /// Background color of centered system notice pills.
  final Color systemBubbleColor;

  /// Text color of centered system notice pills.
  final Color systemTextColor;

  /// Color of timestamps and secondary helper metadata.
  final Color metaTextColor;

  /// Icon and label color for `sending`.
  final Color statusSendingColor;

  /// Icon and label color for `sent`.
  final Color statusSentColor;

  /// Icon and label color for `delivered`.
  final Color statusDeliveredColor;

  /// Icon and label color for `read`.
  final Color statusReadColor;

  /// Icon and label color for `failed` and inline error indicators.
  final Color statusFailedColor;

  /// Pill background behind date separator labels.
  final Color dateSeparatorBackgroundColor;

  /// Text color for date separator labels.
  final Color dateSeparatorTextColor;

  /// Line color of the unread divider.
  final Color unreadDividerColor;

  /// Text color of the unread divider label.
  final Color unreadDividerTextColor;

  /// Background color of the offline banner.
  final Color offlineBannerBackgroundColor;

  /// Text and icon color of the offline banner.
  final Color offlineBannerTextColor;

  /// Outer bar background behind the composer.
  final Color composerBackgroundColor;

  /// Input field fill color.
  final Color composerSurfaceColor;

  /// Unfocused input field border color.
  final Color composerBorderColor;

  /// Focused input field border and focus-ring color.
  final Color composerFocusBorderColor;

  /// Input field text color.
  final Color composerTextColor;

  /// Input field placeholder hint color.
  final Color composerHintColor;

  /// Send button background color.
  final Color sendButtonBackgroundColor;

  /// Send button icon color.
  final Color sendButtonForegroundColor;

  /// Jump-to-latest button background color.
  final Color jumpButtonBackgroundColor;

  /// Jump-to-latest button icon and label color.
  final Color jumpButtonForegroundColor;

  /// Avatar fallback circle background color.
  final Color avatarBackgroundColor;

  /// Avatar fallback initials text color.
  final Color avatarForegroundColor;

  /// Outer rounded corner radius for message bubbles.
  final double bubbleRadius;

  /// Tighter corner radius connecting adjacent grouped bubbles.
  final double bubbleCompactRadius;

  /// Maximum width of a single message bubble on wide screens.
  final double maxBubbleWidth;

  /// Maximum centered column width of the chat pane on wide screens.
  final double maxContentWidth;

  /// Diameter of sender avatars.
  final double avatarSize;

  /// Horizontal padding on the outer edges of the message list.
  final double horizontalPadding;

  /// Vertical gap between consecutive messages in the same group.
  final double messageSpacing;

  /// Vertical gap between distinct sender groups.
  final double groupSpacing;

  /// Optional override style for message body text.
  final TextStyle? messageTextStyle;

  /// Optional override style for timestamps and delivery status labels.
  final TextStyle? metaTextStyle;

  /// Optional override style for date separator pills.
  final TextStyle? dateTextStyle;

  /// Optional override style for system notice pills.
  final TextStyle? systemTextStyle;

  /// Optional accent stripe and icon color used in reply previews and quotes.
  final Color? replyAccentColor;

  /// Optional background color for quoted reply containers.
  final Color? quoteBackgroundColor;

  /// Optional text color inside quoted reply containers.
  final Color? quoteTextColor;

  /// Optional temporary highlight tint shown after jumping to a quoted message.
  final Color? highlightBackgroundColor;

  /// Optional foreground color for destructive actions such as Delete.
  final Color? destructiveActionColor;

  /// Optional foreground color for deleted message placeholders.
  final Color? deletedTextColor;

  /// Effective accent color for reply UI, falling back to [unreadDividerColor].
  Color get resolvedReplyAccentColor => replyAccentColor ?? unreadDividerColor;

  /// Effective background color for reply quote blocks.
  Color get resolvedQuoteBackgroundColor =>
      quoteBackgroundColor ?? dateSeparatorBackgroundColor;

  /// Effective text color for reply quote blocks.
  Color get resolvedQuoteTextColor => quoteTextColor ?? incomingTextColor;

  /// Effective highlight tint for jump-to-original feedback.
  Color get resolvedHighlightBackgroundColor =>
      highlightBackgroundColor ?? unreadDividerColor.withValues(alpha: 0.22);

  /// Effective foreground color for destructive actions.
  Color get resolvedDestructiveActionColor =>
      destructiveActionColor ?? statusFailedColor;

  /// Effective text color for deleted message placeholders.
  Color get resolvedDeletedTextColor => deletedTextColor ?? metaTextColor;

  @override
  ChatTheme copyWith({
    Color? backgroundColor,
    Color? outgoingBubbleColor,
    Color? outgoingTextColor,
    Color? incomingBubbleColor,
    Color? incomingTextColor,
    Color? incomingBubbleBorderColor,
    Color? systemBubbleColor,
    Color? systemTextColor,
    Color? metaTextColor,
    Color? statusSendingColor,
    Color? statusSentColor,
    Color? statusDeliveredColor,
    Color? statusReadColor,
    Color? statusFailedColor,
    Color? dateSeparatorBackgroundColor,
    Color? dateSeparatorTextColor,
    Color? unreadDividerColor,
    Color? unreadDividerTextColor,
    Color? offlineBannerBackgroundColor,
    Color? offlineBannerTextColor,
    Color? composerBackgroundColor,
    Color? composerSurfaceColor,
    Color? composerBorderColor,
    Color? composerFocusBorderColor,
    Color? composerTextColor,
    Color? composerHintColor,
    Color? sendButtonBackgroundColor,
    Color? sendButtonForegroundColor,
    Color? jumpButtonBackgroundColor,
    Color? jumpButtonForegroundColor,
    Color? avatarBackgroundColor,
    Color? avatarForegroundColor,
    double? bubbleRadius,
    double? bubbleCompactRadius,
    double? maxBubbleWidth,
    double? maxContentWidth,
    double? avatarSize,
    double? horizontalPadding,
    double? messageSpacing,
    double? groupSpacing,
    TextStyle? messageTextStyle,
    TextStyle? metaTextStyle,
    TextStyle? dateTextStyle,
    TextStyle? systemTextStyle,
    Color? replyAccentColor,
    Color? quoteBackgroundColor,
    Color? quoteTextColor,
    Color? highlightBackgroundColor,
    Color? destructiveActionColor,
    Color? deletedTextColor,
  }) {
    return ChatTheme(
      backgroundColor: backgroundColor ?? this.backgroundColor,
      outgoingBubbleColor: outgoingBubbleColor ?? this.outgoingBubbleColor,
      outgoingTextColor: outgoingTextColor ?? this.outgoingTextColor,
      incomingBubbleColor: incomingBubbleColor ?? this.incomingBubbleColor,
      incomingTextColor: incomingTextColor ?? this.incomingTextColor,
      incomingBubbleBorderColor:
          incomingBubbleBorderColor ?? this.incomingBubbleBorderColor,
      systemBubbleColor: systemBubbleColor ?? this.systemBubbleColor,
      systemTextColor: systemTextColor ?? this.systemTextColor,
      metaTextColor: metaTextColor ?? this.metaTextColor,
      statusSendingColor: statusSendingColor ?? this.statusSendingColor,
      statusSentColor: statusSentColor ?? this.statusSentColor,
      statusDeliveredColor: statusDeliveredColor ?? this.statusDeliveredColor,
      statusReadColor: statusReadColor ?? this.statusReadColor,
      statusFailedColor: statusFailedColor ?? this.statusFailedColor,
      dateSeparatorBackgroundColor:
          dateSeparatorBackgroundColor ?? this.dateSeparatorBackgroundColor,
      dateSeparatorTextColor:
          dateSeparatorTextColor ?? this.dateSeparatorTextColor,
      unreadDividerColor: unreadDividerColor ?? this.unreadDividerColor,
      unreadDividerTextColor:
          unreadDividerTextColor ?? this.unreadDividerTextColor,
      offlineBannerBackgroundColor:
          offlineBannerBackgroundColor ?? this.offlineBannerBackgroundColor,
      offlineBannerTextColor:
          offlineBannerTextColor ?? this.offlineBannerTextColor,
      composerBackgroundColor:
          composerBackgroundColor ?? this.composerBackgroundColor,
      composerSurfaceColor: composerSurfaceColor ?? this.composerSurfaceColor,
      composerBorderColor: composerBorderColor ?? this.composerBorderColor,
      composerFocusBorderColor:
          composerFocusBorderColor ?? this.composerFocusBorderColor,
      composerTextColor: composerTextColor ?? this.composerTextColor,
      composerHintColor: composerHintColor ?? this.composerHintColor,
      sendButtonBackgroundColor:
          sendButtonBackgroundColor ?? this.sendButtonBackgroundColor,
      sendButtonForegroundColor:
          sendButtonForegroundColor ?? this.sendButtonForegroundColor,
      jumpButtonBackgroundColor:
          jumpButtonBackgroundColor ?? this.jumpButtonBackgroundColor,
      jumpButtonForegroundColor:
          jumpButtonForegroundColor ?? this.jumpButtonForegroundColor,
      avatarBackgroundColor:
          avatarBackgroundColor ?? this.avatarBackgroundColor,
      avatarForegroundColor:
          avatarForegroundColor ?? this.avatarForegroundColor,
      bubbleRadius: bubbleRadius ?? this.bubbleRadius,
      bubbleCompactRadius: bubbleCompactRadius ?? this.bubbleCompactRadius,
      maxBubbleWidth: maxBubbleWidth ?? this.maxBubbleWidth,
      maxContentWidth: maxContentWidth ?? this.maxContentWidth,
      avatarSize: avatarSize ?? this.avatarSize,
      horizontalPadding: horizontalPadding ?? this.horizontalPadding,
      messageSpacing: messageSpacing ?? this.messageSpacing,
      groupSpacing: groupSpacing ?? this.groupSpacing,
      messageTextStyle: messageTextStyle ?? this.messageTextStyle,
      metaTextStyle: metaTextStyle ?? this.metaTextStyle,
      dateTextStyle: dateTextStyle ?? this.dateTextStyle,
      systemTextStyle: systemTextStyle ?? this.systemTextStyle,
      replyAccentColor: replyAccentColor ?? this.replyAccentColor,
      quoteBackgroundColor: quoteBackgroundColor ?? this.quoteBackgroundColor,
      quoteTextColor: quoteTextColor ?? this.quoteTextColor,
      highlightBackgroundColor:
          highlightBackgroundColor ?? this.highlightBackgroundColor,
      destructiveActionColor:
          destructiveActionColor ?? this.destructiveActionColor,
      deletedTextColor: deletedTextColor ?? this.deletedTextColor,
    );
  }

  @override
  ChatTheme lerp(ThemeExtension<ChatTheme>? other, double t) {
    if (other is! ChatTheme) return this;
    return ChatTheme(
      backgroundColor: Color.lerp(backgroundColor, other.backgroundColor, t)!,
      outgoingBubbleColor: Color.lerp(
        outgoingBubbleColor,
        other.outgoingBubbleColor,
        t,
      )!,
      outgoingTextColor: Color.lerp(
        outgoingTextColor,
        other.outgoingTextColor,
        t,
      )!,
      incomingBubbleColor: Color.lerp(
        incomingBubbleColor,
        other.incomingBubbleColor,
        t,
      )!,
      incomingTextColor: Color.lerp(
        incomingTextColor,
        other.incomingTextColor,
        t,
      )!,
      incomingBubbleBorderColor: Color.lerp(
        incomingBubbleBorderColor,
        other.incomingBubbleBorderColor,
        t,
      )!,
      systemBubbleColor: Color.lerp(
        systemBubbleColor,
        other.systemBubbleColor,
        t,
      )!,
      systemTextColor: Color.lerp(systemTextColor, other.systemTextColor, t)!,
      metaTextColor: Color.lerp(metaTextColor, other.metaTextColor, t)!,
      statusSendingColor: Color.lerp(
        statusSendingColor,
        other.statusSendingColor,
        t,
      )!,
      statusSentColor: Color.lerp(statusSentColor, other.statusSentColor, t)!,
      statusDeliveredColor: Color.lerp(
        statusDeliveredColor,
        other.statusDeliveredColor,
        t,
      )!,
      statusReadColor: Color.lerp(statusReadColor, other.statusReadColor, t)!,
      statusFailedColor: Color.lerp(
        statusFailedColor,
        other.statusFailedColor,
        t,
      )!,
      dateSeparatorBackgroundColor: Color.lerp(
        dateSeparatorBackgroundColor,
        other.dateSeparatorBackgroundColor,
        t,
      )!,
      dateSeparatorTextColor: Color.lerp(
        dateSeparatorTextColor,
        other.dateSeparatorTextColor,
        t,
      )!,
      unreadDividerColor: Color.lerp(
        unreadDividerColor,
        other.unreadDividerColor,
        t,
      )!,
      unreadDividerTextColor: Color.lerp(
        unreadDividerTextColor,
        other.unreadDividerTextColor,
        t,
      )!,
      offlineBannerBackgroundColor: Color.lerp(
        offlineBannerBackgroundColor,
        other.offlineBannerBackgroundColor,
        t,
      )!,
      offlineBannerTextColor: Color.lerp(
        offlineBannerTextColor,
        other.offlineBannerTextColor,
        t,
      )!,
      composerBackgroundColor: Color.lerp(
        composerBackgroundColor,
        other.composerBackgroundColor,
        t,
      )!,
      composerSurfaceColor: Color.lerp(
        composerSurfaceColor,
        other.composerSurfaceColor,
        t,
      )!,
      composerBorderColor: Color.lerp(
        composerBorderColor,
        other.composerBorderColor,
        t,
      )!,
      composerFocusBorderColor: Color.lerp(
        composerFocusBorderColor,
        other.composerFocusBorderColor,
        t,
      )!,
      composerTextColor: Color.lerp(
        composerTextColor,
        other.composerTextColor,
        t,
      )!,
      composerHintColor: Color.lerp(
        composerHintColor,
        other.composerHintColor,
        t,
      )!,
      sendButtonBackgroundColor: Color.lerp(
        sendButtonBackgroundColor,
        other.sendButtonBackgroundColor,
        t,
      )!,
      sendButtonForegroundColor: Color.lerp(
        sendButtonForegroundColor,
        other.sendButtonForegroundColor,
        t,
      )!,
      jumpButtonBackgroundColor: Color.lerp(
        jumpButtonBackgroundColor,
        other.jumpButtonBackgroundColor,
        t,
      )!,
      jumpButtonForegroundColor: Color.lerp(
        jumpButtonForegroundColor,
        other.jumpButtonForegroundColor,
        t,
      )!,
      avatarBackgroundColor: Color.lerp(
        avatarBackgroundColor,
        other.avatarBackgroundColor,
        t,
      )!,
      avatarForegroundColor: Color.lerp(
        avatarForegroundColor,
        other.avatarForegroundColor,
        t,
      )!,
      bubbleRadius: lerpDouble(bubbleRadius, other.bubbleRadius, t)!,
      bubbleCompactRadius: lerpDouble(
        bubbleCompactRadius,
        other.bubbleCompactRadius,
        t,
      )!,
      maxBubbleWidth: lerpDouble(maxBubbleWidth, other.maxBubbleWidth, t)!,
      maxContentWidth: lerpDouble(maxContentWidth, other.maxContentWidth, t)!,
      avatarSize: lerpDouble(avatarSize, other.avatarSize, t)!,
      horizontalPadding: lerpDouble(
        horizontalPadding,
        other.horizontalPadding,
        t,
      )!,
      messageSpacing: lerpDouble(messageSpacing, other.messageSpacing, t)!,
      groupSpacing: lerpDouble(groupSpacing, other.groupSpacing, t)!,
      messageTextStyle: TextStyle.lerp(
        messageTextStyle,
        other.messageTextStyle,
        t,
      ),
      metaTextStyle: TextStyle.lerp(metaTextStyle, other.metaTextStyle, t),
      dateTextStyle: TextStyle.lerp(dateTextStyle, other.dateTextStyle, t),
      systemTextStyle: TextStyle.lerp(
        systemTextStyle,
        other.systemTextStyle,
        t,
      ),
      replyAccentColor: Color.lerp(
        resolvedReplyAccentColor,
        other.resolvedReplyAccentColor,
        t,
      ),
      quoteBackgroundColor: Color.lerp(
        resolvedQuoteBackgroundColor,
        other.resolvedQuoteBackgroundColor,
        t,
      ),
      quoteTextColor: Color.lerp(
        resolvedQuoteTextColor,
        other.resolvedQuoteTextColor,
        t,
      ),
      highlightBackgroundColor: Color.lerp(
        resolvedHighlightBackgroundColor,
        other.resolvedHighlightBackgroundColor,
        t,
      ),
      destructiveActionColor: Color.lerp(
        resolvedDestructiveActionColor,
        other.resolvedDestructiveActionColor,
        t,
      ),
      deletedTextColor: Color.lerp(
        resolvedDeletedTextColor,
        other.resolvedDeletedTextColor,
        t,
      ),
    );
  }
}
