import 'package:flutter/foundation.dart';

/// A message draft produced by the composer when the user submits input.
@immutable
final class ChatDraft {
  /// Creates a message draft containing [text] and an optional [clientId].
  const ChatDraft({required this.text, this.clientId});

  /// Raw message text entered by the user.
  final String text;

  /// Optional client-generated unique ID the host may reuse when inserting an
  /// optimistic message into `ChatController`.
  final String? clientId;

  /// Whether [text] contains at least one non-whitespace character.
  bool get hasContent => text.trim().isNotEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatDraft &&
        other.text == text &&
        other.clientId == clientId;
  }

  @override
  int get hashCode => Object.hash(text, clientId);

  @override
  String toString() => 'ChatDraft(clientId: $clientId, length: ${text.length})';
}
