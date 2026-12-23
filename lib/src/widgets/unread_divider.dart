import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';

/// Horizontal rule and label separating read history from newly arrived
/// unread messages.
class UnreadDivider extends StatelessWidget {
  /// Creates an unread divider.
  const UnreadDivider({super.key, required this.strings});

  /// Localized string table providing [ChatStrings.unreadDivider].
  final ChatStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final style = (theme.metaTextStyle ?? textTheme.labelSmall)?.copyWith(
      color: theme.unreadDividerTextColor,
      fontWeight: FontWeight.w700,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Semantics(
        container: true,
        header: true,
        label: strings.unreadDivider,
        excludeSemantics: true,
        child: Row(
          children: <Widget>[
            Expanded(
              child: Divider(
                color: theme.unreadDividerColor,
                thickness: 1,
                height: 1,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(strings.unreadDivider, style: style),
            ),
            Expanded(
              child: Divider(
                color: theme.unreadDividerColor,
                thickness: 1,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
