import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'chat_message.dart';

/// Descriptor for a single action shown in a message action menu or sheet.
///
/// Built-in default actions use [replyId], [copyId], [editId], and [deleteId].
/// Hosts can add, remove, or reorder actions via `ChatView.messageActionsBuilder`
/// without modifying package code.
@immutable
final class ChatMessageAction {
  /// Creates a message action descriptor.
  const ChatMessageAction({
    required this.id,
    required this.label,
    required this.icon,
    this.isDestructive = false,
    this.enabled = true,
    this.onSelected,
  }) : assert(id != '', 'ChatMessageAction.id must not be empty.');

  /// Stable action ID for the built-in Reply action.
  static const String replyId = 'reply';

  /// Stable action ID for the built-in Copy action.
  static const String copyId = 'copy';

  /// Stable action ID for the built-in Edit action.
  static const String editId = 'edit';

  /// Stable action ID for the built-in Delete action.
  static const String deleteId = 'delete';

  /// Unique identifier for this action within a message menu.
  final String id;

  /// Human-readable label shown in the menu and exposed to screen readers.
  final String label;

  /// Leading icon displayed alongside [label].
  final IconData icon;

  /// Whether this action should be styled as destructive (for example Delete).
  final bool isDestructive;

  /// Whether the action is currently selectable.
  final bool enabled;

  /// Optional custom handler invoked when this action is selected.
  ///
  /// Built-in actions leave this `null` and are handled directly by `ChatView`
  /// so host callbacks, draft restoration, and delete confirmations stay
  /// consistent.
  final FutureOr<void> Function(BuildContext context, ChatMessage message)?
  onSelected;

  /// Returns a copy of this action with selected fields replaced.
  ChatMessageAction copyWith({
    String? id,
    String? label,
    IconData? icon,
    bool? isDestructive,
    bool? enabled,
    FutureOr<void> Function(BuildContext context, ChatMessage message)?
    onSelected,
  }) {
    return ChatMessageAction(
      id: id ?? this.id,
      label: label ?? this.label,
      icon: icon ?? this.icon,
      isDestructive: isDestructive ?? this.isDestructive,
      enabled: enabled ?? this.enabled,
      onSelected: onSelected ?? this.onSelected,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatMessageAction &&
        other.id == id &&
        other.label == label &&
        other.icon == icon &&
        other.isDestructive == isDestructive &&
        other.enabled == enabled &&
        other.onSelected == onSelected;
  }

  @override
  int get hashCode =>
      Object.hash(id, label, icon, isDestructive, enabled, onSelected);

  @override
  String toString() => 'ChatMessageAction(id: $id, label: $label)';
}
