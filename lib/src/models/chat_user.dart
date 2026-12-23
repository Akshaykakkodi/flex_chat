import 'package:flutter/widgets.dart';

/// Lightweight descriptor for a message sender.
///
/// `flex_chat` does not fetch or cache images itself; provide [avatarBuilder]
/// when you need custom avatar loading, caching, or placeholder behavior.
@immutable
final class ChatUser {
  /// Creates a user descriptor with a stable unique [id].
  const ChatUser({
    required this.id,
    this.displayName,
    this.avatarUrl,
    this.avatarBuilder,
  }) : assert(id != '', 'ChatUser.id must not be empty.');

  /// Stable unique identifier matching `ChatView.currentUserId` for outgoing
  /// messages.
  final String id;

  /// Optional name shown in accessibility labels and avatar initials fallback.
  final String? displayName;

  /// Optional network image URL for default avatar rendering.
  final String? avatarUrl;

  /// Optional host-supplied avatar widget builder.
  final WidgetBuilder? avatarBuilder;

  /// Returns uppercase initials derived from [displayName] (or [id] if absent).
  String get initials {
    final source = (displayName ?? id).trim();
    if (source.isEmpty) return '?';
    final parts = source.split(RegExp(r'\s+'));
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0].characters.first}${parts[1].characters.first}'
          .toUpperCase();
    }
    return source.characters.first.toUpperCase();
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatUser &&
        other.id == id &&
        other.displayName == displayName &&
        other.avatarUrl == avatarUrl &&
        other.avatarBuilder == avatarBuilder;
  }

  @override
  int get hashCode => Object.hash(id, displayName, avatarUrl, avatarBuilder);

  @override
  String toString() => 'ChatUser(id: $id, displayName: $displayName)';
}
