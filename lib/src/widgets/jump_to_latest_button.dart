import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';

/// Floating action pill shown when the user scrolls away from the latest
/// messages, with a minimum 48 dp touch target and optional new-message badge.
class JumpToLatestButton extends StatelessWidget {
  /// Creates a jump-to-latest button.
  const JumpToLatestButton({
    super.key,
    required this.strings,
    required this.onPressed,
    this.unreadCount = 0,
  });

  /// Localized string table providing [ChatStrings.jumpToLatest].
  final ChatStrings strings;

  /// Invoked when the user taps the button.
  final VoidCallback onPressed;

  /// Number of newly arrived messages below the current viewport.
  final int unreadCount;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final label = unreadCount > 0
        ? '${strings.jumpToLatest} ($unreadCount)'
        : strings.jumpToLatest;

    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: Material(
          color: theme.jumpButtonBackgroundColor,
          elevation: 3,
          shadowColor: Colors.black26,
          shape: StadiumBorder(
            side: BorderSide(color: theme.composerBorderColor, width: 1),
          ),
          child: InkWell(
            onTap: onPressed,
            customBorder: const StadiumBorder(),
            focusColor: theme.composerFocusBorderColor.withValues(alpha: 0.25),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: unreadCount > 0 ? 14 : 12,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(
                      Icons.arrow_downward_rounded,
                      size: 20,
                      color: theme.jumpButtonForegroundColor,
                    ),
                    if (unreadCount > 0) ...<Widget>[
                      const SizedBox(width: 6),
                      Text(
                        unreadCount > 99 ? '99+' : '$unreadCount',
                        style: TextStyle(
                          color: theme.jumpButtonForegroundColor,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
