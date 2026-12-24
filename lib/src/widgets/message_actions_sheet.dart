import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../controller/chat_controller.dart';
import '../models/chat_message.dart';
import '../models/chat_message_action.dart';

/// Shows an accessible action sheet bound live to [controller] for [messageId].
///
/// If the message is updated while the sheet is open, available actions refresh
/// immediately. If it is removed or marked deleted (leaving no actions), the
/// sheet closes automatically.
Future<void> showMessageActionsSheet({
  required BuildContext context,
  required ChatController controller,
  required String messageId,
  required ChatStrings strings,
  required ChatTheme theme,
  required List<ChatMessageAction> Function(ChatMessage message) actionsFor,
  required FutureOr<void> Function(
    ChatMessage message,
    ChatMessageAction action,
  )
  onActionSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      return _LiveMessageActionsSheet(
        controller: controller,
        messageId: messageId,
        strings: strings,
        theme: theme,
        actionsFor: actionsFor,
        onActionSelected: (message, action) {
          Navigator.of(sheetContext).pop();
          unawaited(Future<void>.sync(() => onActionSelected(message, action)));
        },
      );
    },
  );
}

class _LiveMessageActionsSheet extends StatefulWidget {
  const _LiveMessageActionsSheet({
    required this.controller,
    required this.messageId,
    required this.strings,
    required this.theme,
    required this.actionsFor,
    required this.onActionSelected,
  });

  final ChatController controller;
  final String messageId;
  final ChatStrings strings;
  final ChatTheme theme;
  final List<ChatMessageAction> Function(ChatMessage message) actionsFor;
  final void Function(ChatMessage message, ChatMessageAction action)
  onActionSelected;

  @override
  State<_LiveMessageActionsSheet> createState() =>
      _LiveMessageActionsSheetState();
}

class _LiveMessageActionsSheetState extends State<_LiveMessageActionsSheet> {
  bool _dismissScheduled = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
    widget.controller.listVersion.addListener(_handleControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    widget.controller.listVersion.removeListener(_handleControllerChanged);
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) return;
    final message = widget.controller.byId(widget.messageId);
    if (message == null ||
        message.isDeleted ||
        widget.actionsFor(message).isEmpty) {
      _dismissIfCurrent();
      return;
    }
    setState(() {});
  }

  void _dismissIfCurrent() {
    if (_dismissScheduled) return;
    _dismissScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && route.isCurrent) {
        Navigator.of(context).pop();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.controller.byId(widget.messageId);
    final actions = message == null
        ? const <ChatMessageAction>[]
        : widget.actionsFor(message);

    if (message == null || message.isDeleted || actions.isEmpty) {
      _dismissIfCurrent();
      return const SizedBox.shrink();
    }

    final theme = widget.theme;
    final textTheme = Theme.of(context).textTheme;
    final bgColor = theme.composerBackgroundColor;
    final fgColor = theme.incomingTextColor;
    final preview = message.semanticText;

    return SafeArea(
      child: Center(
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Material(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.composerBorderColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  if (preview != null && preview.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                      child: Text(
                        preview,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: theme.metaTextColor,
                        ),
                      ),
                    ),
                  const Divider(height: 1),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: actions.length,
                      itemBuilder: (context, index) {
                        final action = actions[index];
                        final itemColor = action.isDestructive
                            ? theme.resolvedDestructiveActionColor
                            : fgColor;
                        return ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: ListTile(
                            enabled: action.enabled,
                            leading: Icon(
                              action.icon,
                              color: action.enabled
                                  ? itemColor
                                  : theme.metaTextColor,
                            ),
                            title: Text(
                              action.label,
                              style: textTheme.bodyLarge?.copyWith(
                                color: action.enabled
                                    ? itemColor
                                    : theme.metaTextColor,
                                fontWeight: action.isDestructive
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                            ),
                            onTap: action.enabled
                                ? () => widget.onActionSelected(message, action)
                                : null,
                          ),
                        );
                      },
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

/// Shows an accessible confirmation dialog before deleting a message.
Future<bool> showDeleteMessageDialog({
  required BuildContext context,
  required ChatStrings strings,
  required ChatTheme theme,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(strings.deleteConfirmTitle),
        content: Text(strings.deleteConfirmMessage),
        actions: <Widget>[
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(strings.cancelLabel),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: theme.resolvedDestructiveActionColor,
                foregroundColor:
                    ThemeData.estimateBrightnessForColor(
                          theme.resolvedDestructiveActionColor,
                        ) ==
                        Brightness.dark
                    ? Colors.white
                    : const Color(0xFF1A1D21),
                minimumSize: const Size(48, 48),
              ),
              child: Text(strings.deleteLabel),
            ),
          ),
        ],
      );
    },
  );
  return confirmed ?? false;
}
