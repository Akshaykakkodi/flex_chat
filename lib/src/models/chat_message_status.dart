/// Delivery lifecycle for a chat message.
///
/// Messages normally progress forward along
/// `sending -> sent -> delivered -> read`, while `sending -> failed` and
/// `failed -> sending` (retry) are also valid transitions.
enum ChatMessageStatus {
  /// The message has been queued locally and is being sent by the host app.
  sending,

  /// The backend has accepted the message.
  sent,

  /// The message has been delivered to the recipient's device.
  delivered,

  /// The recipient has read the message.
  read,

  /// Sending failed. The host app can retry using the same message ID.
  failed;

  /// Forward progression rank for the delivery chain, or `null` for [failed].
  int? get deliveryRank => switch (this) {
    ChatMessageStatus.sending => 0,
    ChatMessageStatus.sent => 1,
    ChatMessageStatus.delivered => 2,
    ChatMessageStatus.read => 3,
    ChatMessageStatus.failed => null,
  };

  /// Whether moving from [previous] to this status would regress the forward
  /// delivery chain (`sending < sent < delivered < read`).
  ///
  /// Transitions involving [failed] are never considered regressions so that
  /// `sending -> failed` and `failed -> sending` retries always succeed.
  bool isDeliveryRegressionFrom(ChatMessageStatus previous) {
    final prevRank = previous.deliveryRank;
    final nextRank = deliveryRank;
    if (prevRank == null || nextRank == null) {
      return false;
    }
    return nextRank < prevRank;
  }
}
