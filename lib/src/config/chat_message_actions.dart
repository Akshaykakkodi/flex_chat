import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../models/chat_message.dart';
import '../models/chat_message_action.dart';
import '../models/chat_message_status.dart';

/// Builds a host-customizable list of [ChatMessageAction]s for [message].
typedef ChatMessageActionsBuilder = List<ChatMessageAction> Function(
  ChatMessage message,
  List<ChatMessageAction> defaultActions,
);

/// Computes the filtered list of built-in actions for [message], then passes
/// it to [messageActionsBuilder] when supplied so hosts can add, remove, or
/// reorder actions without modifying package code.
List<ChatMessageAction> resolveMessageActions({
  required ChatMessage message,
  required ChatStrings strings,
  required bool allowReply,
  FutureOr<void> Function(ChatMessage message, String newText)? onEdit,
  FutureOr<void> Function(ChatMessage message)? onDelete,
  bool Function(ChatMessage message)? canEdit,
  bool Function(ChatMessage message)? canDelete,
  ChatMessageActionsBuilder? messageActionsBuilder,
}) {
  final defaults = <ChatMessageAction>[];

  final isConfirmed =
      message.status == ChatMessageStatus.sent ||
      message.status == ChatMessageStatus.delivered ||
      message.status == ChatMessageStatus.read;

  if (!message.isDeleted && message is! SystemChatMessage) {
    if (allowReply && isConfirmed) {
      defaults.add(
        ChatMessageAction(
          id: ChatMessageAction.replyId,
          label: strings.replyLabel,
          icon: Icons.reply_rounded,
        ),
      );
    }

    final text = message.semanticText;
    if (text != null && text.isNotEmpty) {
      defaults.add(
        ChatMessageAction(
          id: ChatMessageAction.copyId,
          label: strings.copyLabel,
          icon: Icons.copy_rounded,
        ),
      );
    }

    if (isConfirmed &&
        message is TextChatMessage &&
        onEdit != null &&
        (canEdit?.call(message) ?? false)) {
      defaults.add(
        ChatMessageAction(
          id: ChatMessageAction.editId,
          label: strings.editLabel,
          icon: Icons.edit_outlined,
        ),
      );
    }

    if (onDelete != null && (canDelete?.call(message) ?? false)) {
      defaults.add(
        ChatMessageAction(
          id: ChatMessageAction.deleteId,
          label: strings.deleteLabel,
          icon: Icons.delete_outline,
          isDestructive: true,
        ),
      );
    }
  }

  if (messageActionsBuilder != null) {
    return messageActionsBuilder(message, defaults);
  }
  return defaults;
}
