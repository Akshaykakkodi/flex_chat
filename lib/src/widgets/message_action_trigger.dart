import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../models/chat_message_action.dart';

/// Wraps a message bubble with accessible action triggers:
/// - Touch long press
/// - Secondary click (right-click) on web and desktop
/// - Hover / focus "More" button on web and desktop
/// - Keyboard shortcut (`Shift+F10` or `ContextMenu` key)
/// - Screen-reader custom semantics actions
class MessageActionTrigger extends StatefulWidget {
  /// Creates an action trigger wrapper around [child].
  const MessageActionTrigger({
    super.key,
    required this.child,
    required this.isMine,
    required this.actions,
    required this.strings,
    required this.onOpenActions,
    required this.onCustomSemanticsAction,
  });

  /// Bubble row content wrapped by this trigger.
  final Widget child;

  /// Whether the message is outgoing (controls hover button placement).
  final bool isMine;

  /// Actions available for this message; empty disables triggers.
  final List<ChatMessageAction> actions;

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Opens the live message actions sheet.
  final VoidCallback onOpenActions;

  /// Executes a single action directly from screen-reader custom actions.
  final ValueChanged<ChatMessageAction> onCustomSemanticsAction;

  @override
  State<MessageActionTrigger> createState() => _MessageActionTriggerState();
}

class _MessageActionTriggerState extends State<MessageActionTrigger> {
  bool _isHovered = false;
  bool _hasFocus = false;

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (widget.actions.isEmpty || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final isContextKey = key == LogicalKeyboardKey.contextMenu;
    final isShiftF10 =
        key == LogicalKeyboardKey.f10 &&
        HardwareKeyboard.instance.isShiftPressed;
    if (isContextKey || isShiftF10) {
      widget.onOpenActions();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.actions.isEmpty) {
      return widget.child;
    }

    final theme = ChatTheme.of(context);
    final showHoverButton = _isHovered || _hasFocus;
    final customSemantics = <CustomSemanticsAction, VoidCallback>{
      for (final action in widget.actions)
        if (action.enabled)
          CustomSemanticsAction(label: action.label): () =>
              widget.onCustomSemanticsAction(action),
    };

    return Semantics(
      customSemanticsActions: customSemantics,
      child: Focus(
        onFocusChange: (focused) {
          if (_hasFocus != focused) {
            setState(() => _hasFocus = focused);
          }
        },
        onKeyEvent: _handleKeyEvent,
        child: MouseRegion(
          onEnter: (_) {
            if (!_isHovered) setState(() => _isHovered = true);
          },
          onExit: (_) {
            if (_isHovered) setState(() => _isHovered = false);
          },
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onLongPress: widget.onOpenActions,
            onSecondaryTapUp: (_) => widget.onOpenActions(),
            child: Stack(
              alignment: widget.isMine
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.centerEnd,
              children: <Widget>[
                widget.child,
                if (showHoverButton)
                  PositionedDirectional(
                    start: widget.isMine ? 4 : null,
                    end: widget.isMine ? null : 4,
                    child: Material(
                      color: theme.composerBackgroundColor.withValues(
                        alpha: 0.92,
                      ),
                      shape: CircleBorder(
                        side: BorderSide(color: theme.composerBorderColor),
                      ),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          tooltip: widget.strings.messageActionsLabel,
                          onPressed: widget.onOpenActions,
                          icon: Icon(
                            Icons.more_horiz_rounded,
                            size: 20,
                            color: theme.metaTextColor,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
