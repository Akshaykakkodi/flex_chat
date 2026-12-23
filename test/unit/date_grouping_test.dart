import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const alice = ChatUser(id: 'u1', displayName: 'Alice');
  const bob = ChatUser(id: 'u2', displayName: 'Bob');

  TextChatMessage msg(String id, DateTime at, {ChatUser sender = alice}) {
    return TextChatMessage(id: id, sender: sender, createdAt: at, text: id);
  }

  test('isSameCalendarDay compares local calendar dates', () {
    final a = DateTime(2026, 12, 23, 0, 5);
    final b = DateTime(2026, 12, 23, 23, 55);
    final c = DateTime(2026, 12, 24, 0, 1);

    expect(isSameCalendarDay(a, b), isTrue);
    expect(isSameCalendarDay(a, c), isFalse);
  });

  test('groups consecutive messages from same sender within window', () {
    final t0 = DateTime(2026, 12, 23, 10, 0);
    final m1 = msg('1', t0);
    final m2 = msg('2', t0.add(const Duration(minutes: 2)));
    final m3 = msg('3', t0.add(const Duration(minutes: 5)));
    final m4 = msg('4', t0.add(const Duration(minutes: 15)));

    expect(areMessagesInSameGroup(m1, m2), isTrue);
    expect(areMessagesInSameGroup(m2, m3), isTrue);
    expect(areMessagesInSameGroup(m3, m4), isFalse);
  });

  test('breaks grouping across senders, days, and system messages', () {
    final day1 = DateTime(2026, 12, 23, 23, 59);
    final day2 = DateTime(2026, 12, 24, 0, 1);

    final aliceMsg = msg('1', day1, sender: alice);
    final bobMsg = msg('2', day1.add(const Duration(seconds: 30)), sender: bob);
    final nextDayMsg = msg('3', day2, sender: alice);
    final systemMsg = SystemChatMessage(
      id: 's',
      sender: alice,
      createdAt: day1,
      text: 'Notice',
    );

    expect(areMessagesInSameGroup(aliceMsg, bobMsg), isFalse);
    expect(areMessagesInSameGroup(aliceMsg, nextDayMsg), isFalse);
    expect(areMessagesInSameGroup(aliceMsg, systemMsg), isFalse);
    expect(shouldShowDateSeparator(null, aliceMsg), isTrue);
    expect(shouldShowDateSeparator(aliceMsg, nextDayMsg), isTrue);
  });

  test('computeMessageGroupPosition splits groups at unread boundary', () {
    final t0 = DateTime(2026, 12, 23, 10, 0);
    final m1 = msg('1', t0);
    final m2 = msg('2', t0.add(const Duration(minutes: 1)));

    final pos1 = computeMessageGroupPosition(
      previous: null,
      current: m1,
      next: m2,
      unreadBoundaryAfterCurrent: true,
    );
    final pos2 = computeMessageGroupPosition(
      previous: m1,
      current: m2,
      next: null,
      unreadBoundaryBeforeCurrent: true,
    );

    expect(pos1.showDateSeparator, isTrue);
    expect(pos1.isFirstInGroup, isTrue);
    expect(pos1.isLastInGroup, isTrue);

    expect(pos2.showDateSeparator, isFalse);
    expect(pos2.isFirstInGroup, isTrue);
    expect(pos2.isLastInGroup, isTrue);
  });
}
