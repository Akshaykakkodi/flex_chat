import 'package:flutter/foundation.dart';

import 'chat_failure.dart';
import 'chat_message_status.dart';
import 'chat_reply_reference.dart';
import 'chat_user.dart';

/// Base class for all immutable chat messages.
///
/// Subclass [ChatMessage] to add custom message types (for example attachments,
/// voice notes, polls, reactions, or rich cards) without modifying core
/// `flex_chat` code. Register a matching renderer in `ChatView.messageBuilders`.
@immutable
abstract class ChatMessage {
  /// Creates a message with a stable unique [id], [sender], and [createdAt].
  const ChatMessage({
    required this.id,
    required this.sender,
    required this.createdAt,
    this.status = ChatMessageStatus.sent,
    this.revision = 0,
    this.updatedAt,
    this.failure,
    this.replyTo,
    this.isEdited = false,
    this.editedAt,
    this.isDeleted = false,
    this.metadata = const <String, Object?>{},
  }) : assert(id != '', 'ChatMessage.id must not be empty.'),
       assert(revision >= 0, 'ChatMessage.revision must not be negative.');

  /// Stable unique identifier across optimistic and confirmed states.
  final String id;

  /// Author of the message.
  final ChatUser sender;

  /// Creation timestamp used for chronological sorting, grouping, and date
  /// separators.
  final DateTime createdAt;

  /// Delivery status of the message.
  final ChatMessageStatus status;

  /// Monotonically increasing version number used to ignore out-of-order
  /// updates.
  final int revision;

  /// Optional timestamp of the latest update. Used as a secondary guard against
  /// out-of-order updates when [revision] values tie.
  final DateTime? updatedAt;

  /// Optional safe user-facing failure reason when [status] is
  /// [ChatMessageStatus.failed].
  final ChatFailure? failure;

  /// Optional reference to an earlier message being replied to.
  final ChatReplyReference? replyTo;

  /// Whether this message has been edited after sending.
  final bool isEdited;

  /// Optional timestamp indicating when this message was last edited.
  final DateTime? editedAt;

  /// Whether this message has been deleted and should render a placeholder.
  final bool isDeleted;

  /// Optional host-defined immutable metadata payload.
  final Map<String, Object?> metadata;

  /// Whether this message should visually group with adjacent messages from
  /// the same sender.
  ///
  /// Defaults to `true` for normal messages and `false` for
  /// [SystemChatMessage].
  bool get isGroupable => true;

  /// Plain-text summary used for default accessibility announcements, copy,
  /// and fallback rendering. Returns `null` when [isDeleted] is `true`.
  String? get semanticText => null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other.runtimeType == runtimeType &&
        other is ChatMessage &&
        other.id == id &&
        other.sender == sender &&
        other.createdAt == createdAt &&
        other.status == status &&
        other.revision == revision &&
        other.updatedAt == updatedAt &&
        other.failure == failure &&
        other.replyTo == replyTo &&
        other.isEdited == isEdited &&
        other.editedAt == editedAt &&
        other.isDeleted == isDeleted &&
        mapEquals(other.metadata, metadata);
  }

  @override
  int get hashCode => Object.hash(
    runtimeType,
    id,
    sender,
    createdAt,
    status,
    revision,
    updatedAt,
    failure,
    replyTo,
    isEdited,
    editedAt,
    isDeleted,
    Object.hashAllUnordered(
      metadata.entries.map((entry) => Object.hash(entry.key, entry.value)),
    ),
  );
}

/// Built-in plain text chat message.
@immutable
final class TextChatMessage extends ChatMessage {
  /// Creates an immutable plain-text message.
  const TextChatMessage({
    required super.id,
    required super.sender,
    required super.createdAt,
    required this.text,
    super.status,
    super.revision,
    super.updatedAt,
    super.failure,
    super.replyTo,
    super.isEdited,
    super.editedAt,
    super.isDeleted,
    super.metadata,
  });

  /// Plain text body displayed inside the message bubble.
  final String text;

  @override
  String? get semanticText => isDeleted ? null : text;

  /// Returns a copy of this message with the given fields replaced.
  ///
  /// Set [clearFailure] to `true` to remove [failure] (for example when
  /// retrying a failed message). Set [clearReplyTo] to `true` to remove
  /// [replyTo].
  TextChatMessage copyWith({
    String? id,
    ChatUser? sender,
    DateTime? createdAt,
    String? text,
    ChatMessageStatus? status,
    int? revision,
    DateTime? updatedAt,
    ChatFailure? failure,
    bool clearFailure = false,
    ChatReplyReference? replyTo,
    bool clearReplyTo = false,
    bool? isEdited,
    DateTime? editedAt,
    bool? isDeleted,
    Map<String, Object?>? metadata,
  }) {
    return TextChatMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      createdAt: createdAt ?? this.createdAt,
      text: text ?? this.text,
      status: status ?? this.status,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      failure: clearFailure ? null : (failure ?? this.failure),
      replyTo: clearReplyTo ? null : (replyTo ?? this.replyTo),
      isEdited: isEdited ?? this.isEdited,
      editedAt: editedAt ?? this.editedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TextChatMessage && super == other && other.text == text;
  }

  @override
  int get hashCode => Object.hash(super.hashCode, text);

  @override
  String toString() =>
      'TextChatMessage(id: $id, status: ${status.name}, rev: $revision, edited: $isEdited, deleted: $isDeleted)';
}

/// Built-in centered informational notice (such as "Conversation started").
@immutable
final class SystemChatMessage extends ChatMessage {
  /// Creates an immutable system notice message.
  const SystemChatMessage({
    required super.id,
    required super.sender,
    required super.createdAt,
    required this.text,
    super.revision,
    super.updatedAt,
    super.isDeleted,
    super.metadata,
  }) : super(status: ChatMessageStatus.sent);

  /// Text shown inside the centered system pill.
  final String text;

  @override
  bool get isGroupable => false;

  @override
  String? get semanticText => isDeleted ? null : text;

  /// Returns a copy of this system message with the given fields replaced.
  SystemChatMessage copyWith({
    String? id,
    ChatUser? sender,
    DateTime? createdAt,
    String? text,
    int? revision,
    DateTime? updatedAt,
    bool? isDeleted,
    Map<String, Object?>? metadata,
  }) {
    return SystemChatMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      createdAt: createdAt ?? this.createdAt,
      text: text ?? this.text,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SystemChatMessage && super == other && other.text == text;
  }

  @override
  int get hashCode => Object.hash(super.hashCode, text);

  @override
  String toString() => 'SystemChatMessage(id: $id, rev: $revision)';
}
