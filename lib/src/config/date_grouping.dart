import '../models/chat_message.dart';

/// Returns `true` when [a] and [b] fall on the same local calendar day.
bool isSameCalendarDay(DateTime a, DateTime b) {
  final localA = a.toLocal();
  final localB = b.toLocal();
  return localA.year == localB.year &&
      localA.month == localB.month &&
      localA.day == localB.day;
}

/// Returns `true` when a date separator should be shown before [current],
/// given the immediately preceding (older) message [previous].
bool shouldShowDateSeparator(ChatMessage? previous, ChatMessage current) {
  if (previous == null) {
    return true;
  }
  return !isSameCalendarDay(previous.createdAt, current.createdAt);
}

/// Returns `true` when [first] (older) and [second] (newer) belong to the same
/// visual bubble group.
///
/// Messages group only when both are [ChatMessage.isGroupable], share the same
/// sender ID, fall on the same local calendar day, and are separated by no more
/// than [groupingWindow].
bool areMessagesInSameGroup(
  ChatMessage? first,
  ChatMessage? second, {
  Duration groupingWindow = const Duration(minutes: 5),
}) {
  if (first == null || second == null) {
    return false;
  }
  if (!first.isGroupable || !second.isGroupable) {
    return false;
  }
  if (first.sender.id != second.sender.id) {
    return false;
  }
  if (!isSameCalendarDay(first.createdAt, second.createdAt)) {
    return false;
  }
  final delta = second.createdAt.difference(first.createdAt).abs();
  return delta <= groupingWindow;
}

/// Visual position metadata for a single message inside the chat list.
final class MessageGroupPosition {
  /// Creates grouping metadata for a single row.
  const MessageGroupPosition({
    required this.showDateSeparator,
    required this.isFirstInGroup,
    required this.isLastInGroup,
  });

  /// Whether a calendar date separator should appear above this message.
  final bool showDateSeparator;

  /// Whether this message starts a new sender group.
  final bool isFirstInGroup;

  /// Whether this message ends a sender group.
  final bool isLastInGroup;
}

/// Computes visual grouping metadata for [current] using its immediate older
/// neighbor ([previous]) and immediate newer neighbor ([next]).
///
/// Passing [unreadBoundaryBeforeCurrent] as `true` forces a visual break so
/// bubbles never merge across the unread divider.
MessageGroupPosition computeMessageGroupPosition({
  required ChatMessage? previous,
  required ChatMessage current,
  required ChatMessage? next,
  Duration groupingWindow = const Duration(minutes: 5),
  bool unreadBoundaryBeforeCurrent = false,
  bool unreadBoundaryAfterCurrent = false,
}) {
  final showDateSeparator = shouldShowDateSeparator(previous, current);
  final groupedWithPrevious =
      !showDateSeparator &&
      !unreadBoundaryBeforeCurrent &&
      areMessagesInSameGroup(previous, current, groupingWindow: groupingWindow);
  final groupedWithNext =
      !unreadBoundaryAfterCurrent &&
      areMessagesInSameGroup(current, next, groupingWindow: groupingWindow);

  return MessageGroupPosition(
    showDateSeparator: showDateSeparator,
    isFirstInGroup: !groupedWithPrevious,
    isLastInGroup: !groupedWithNext,
  );
}
