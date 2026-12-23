import '../models/chat_message.dart';

/// Strict chronological comparator sorting messages oldest to newest.
///
/// Uses `DateTime.compareTo` (UTC instant comparison) and breaks ties by
/// [ChatMessage.id] so ordering is deterministic across reloads and platforms.
int compareChatMessages(ChatMessage a, ChatMessage b) {
  final timeComparison = a.createdAt.compareTo(b.createdAt);
  if (timeComparison != 0) {
    return timeComparison;
  }
  return a.id.compareTo(b.id);
}

/// Returns `true` if [incoming] should replace [existing] with the same ID.
///
/// Guards against out-of-order updates using:
/// 1. [ChatMessage.revision] (higher revision wins).
/// 2. [ChatMessage.updatedAt] when revisions tie and both timestamps exist.
/// 3. Forward delivery progression (`sending < sent < delivered < read`) when
///    neither revision nor timestamp differentiates order. Transitions to and
///    from `failed` are always permitted so failures and retries never stall.
bool shouldApplyMessageUpdate(ChatMessage existing, ChatMessage incoming) {
  assert(existing.id == incoming.id, 'Message IDs must match.');

  if (existing == incoming) {
    return false;
  }

  if (incoming.revision < existing.revision) {
    return false;
  }
  if (incoming.revision > existing.revision) {
    return true;
  }

  final existingUpdatedAt = existing.updatedAt;
  final incomingUpdatedAt = incoming.updatedAt;
  if (existingUpdatedAt != null && incomingUpdatedAt != null) {
    if (incomingUpdatedAt.isBefore(existingUpdatedAt)) {
      return false;
    }
    if (incomingUpdatedAt.isAfter(existingUpdatedAt)) {
      return true;
    }
  }

  if (incoming.status.isDeliveryRegressionFrom(existing.status)) {
    return false;
  }

  return true;
}
