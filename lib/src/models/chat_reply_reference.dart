import 'package:flutter/foundation.dart';

/// Immutable reference to an earlier message quoted in a reply.
///
/// Stores a lightweight snapshot ([senderName] and [previewText]) so quotes
/// remain readable even when the original message is not currently loaded.
/// When the original IS loaded in `ChatController`, `flex_chat` displays its
/// live edited text or deleted state.
@immutable
final class ChatReplyReference {
  /// Creates a reply reference pointing to [messageId].
  const ChatReplyReference({
    required this.messageId,
    required this.senderName,
    required this.previewText,
  }) : assert(
         messageId != '',
         'ChatReplyReference.messageId must not be empty.',
       );

  /// Stable unique ID of the original message being replied to.
  final String messageId;

  /// Snapshot display name of the original message's sender.
  final String senderName;

  /// Snapshot preview text shown when the original message is not loaded.
  final String previewText;

  /// Returns a copy with selected fields replaced.
  ChatReplyReference copyWith({
    String? messageId,
    String? senderName,
    String? previewText,
  }) {
    return ChatReplyReference(
      messageId: messageId ?? this.messageId,
      senderName: senderName ?? this.senderName,
      previewText: previewText ?? this.previewText,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatReplyReference &&
        other.messageId == messageId &&
        other.senderName == senderName &&
        other.previewText == previewText;
  }

  @override
  int get hashCode => Object.hash(messageId, senderName, previewText);

  @override
  String toString() =>
      'ChatReplyReference(messageId: $messageId, senderName: $senderName)';
}
