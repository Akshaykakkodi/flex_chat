import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const alice = ChatUser(id: 'u1', displayName: 'Alice');
  const bob = ChatUser(id: 'u2', displayName: 'Bob');
  final baseTime = DateTime.utc(2026, 12, 23, 12, 0);

  TextChatMessage msg(
    String id, {
    int minuteOffset = 0,
    ChatUser sender = alice,
    String text = 'hello',
    ChatMessageStatus status = ChatMessageStatus.sent,
    int revision = 0,
    DateTime? updatedAt,
    ChatFailure? failure,
  }) {
    return TextChatMessage(
      id: id,
      sender: sender,
      createdAt: baseTime.add(Duration(minutes: minuteOffset)),
      text: text,
      status: status,
      revision: revision,
      updatedAt: updatedAt,
      failure: failure,
    );
  }

  group('ChatController insert & ordering', () {
    test('deduplicates and sorts initial messages chronologically', () {
      final controller = ChatController(
        initialMessages: [
          msg('m2', minuteOffset: 2),
          msg('m1', minuteOffset: 1, status: ChatMessageStatus.sending),
          msg('m1', minuteOffset: 1, status: ChatMessageStatus.delivered),
        ],
      );
      addTearDown(controller.dispose);

      expect(controller.messages.map((m) => m.id), ['m1', 'm2']);
      expect(controller.byId('m1')?.status, ChatMessageStatus.delivered);
    });

    test('inserts out-of-order timestamps at the right position', () {
      final controller = ChatController();
      addTearDown(controller.dispose);

      controller
        ..insert(msg('m3', minuteOffset: 3))
        ..insert(msg('m1', minuteOffset: 1))
        ..insert(msg('m2', minuteOffset: 2));

      expect(controller.messages.map((m) => m.id), ['m1', 'm2', 'm3']);
    });

    test('breaks identical timestamp ties deterministically by ID', () {
      final controller = ChatController();
      addTearDown(controller.dispose);

      controller
        ..insert(msg('b', minuteOffset: 0))
        ..insert(msg('a', minuteOffset: 0));

      expect(controller.messages.map((m) => m.id), ['a', 'b']);
    });

    test('inserting a duplicate ID updates instead of duplicating', () {
      final controller = ChatController(
        initialMessages: [
          msg('m1', status: ChatMessageStatus.sending, revision: 0),
        ],
      );
      addTearDown(controller.dispose);

      final applied = controller.insert(
        msg('m1', status: ChatMessageStatus.sent, revision: 1),
      );

      expect(applied, isTrue);
      expect(controller.length, 1);
      expect(controller.byId('m1')?.status, ChatMessageStatus.sent);
    });
  });

  group('ChatController update & out-of-order guards', () {
    test('ignores lower revision updates', () {
      final controller = ChatController(
        initialMessages: [
          msg(
            'm1',
            text: 'v2',
            status: ChatMessageStatus.delivered,
            revision: 2,
          ),
        ],
      );
      addTearDown(controller.dispose);

      final applied = controller.update(
        msg('m1', text: 'v1', status: ChatMessageStatus.sent, revision: 1),
      );

      expect(applied, isFalse);
      expect((controller.byId('m1') as TextChatMessage).text, 'v2');
      expect(controller.byId('m1')?.status, ChatMessageStatus.delivered);
    });

    test('ignores older updatedAt when revision ties', () {
      final controller = ChatController(
        initialMessages: [
          msg(
            'm1',
            text: 'newer',
            updatedAt: baseTime.add(const Duration(seconds: 10)),
          ),
        ],
      );
      addTearDown(controller.dispose);

      final applied = controller.update(
        msg(
          'm1',
          text: 'older',
          updatedAt: baseTime.add(const Duration(seconds: 5)),
        ),
      );

      expect(applied, isFalse);
      expect((controller.byId('m1') as TextChatMessage).text, 'newer');
    });

    test('ignores backward status moves when revision and updatedAt tie', () {
      final controller = ChatController(
        initialMessages: [msg('m1', status: ChatMessageStatus.read)],
      );
      addTearDown(controller.dispose);

      expect(
        controller.update(msg('m1', status: ChatMessageStatus.delivered)),
        isFalse,
      );
      expect(controller.byId('m1')?.status, ChatMessageStatus.read);
    });

    test('allows sending -> failed -> sending retry transitions', () {
      final controller = ChatController(
        initialMessages: [msg('m1', status: ChatMessageStatus.sending)],
      );
      addTearDown(controller.dispose);

      expect(
        controller.update(
          msg(
            'm1',
            status: ChatMessageStatus.failed,
            failure: const ChatFailure(message: 'Failed'),
          ),
        ),
        isTrue,
      );
      expect(controller.byId('m1')?.status, ChatMessageStatus.failed);

      expect(
        controller.update(msg('m1', status: ChatMessageStatus.sending)),
        isTrue,
      );
      expect(controller.byId('m1')?.status, ChatMessageStatus.sending);
    });

    test('does not bump listVersion on status-only update', () {
      final controller = ChatController(
        initialMessages: [
          msg('m1', status: ChatMessageStatus.sending),
          msg('m2', minuteOffset: 1),
        ],
      );
      addTearDown(controller.dispose);

      final item1 = controller.listenableFor('m1')!;
      final item2 = controller.listenableFor('m2')!;
      var listChanges = 0;
      var item1Changes = 0;
      var item2Changes = 0;
      controller.listVersion.addListener(() => listChanges++);
      item1.addListener(() => item1Changes++);
      item2.addListener(() => item2Changes++);

      controller.update(msg('m1', status: ChatMessageStatus.sent));

      expect(listChanges, 0);
      expect(item1Changes, 1);
      expect(item2Changes, 0);
      expect(item1.value.status, ChatMessageStatus.sent);
    });

    test('re-sorts and bumps listVersion when createdAt or sender changes', () {
      final controller = ChatController(
        initialMessages: [
          msg('m1', minuteOffset: 1, sender: alice),
          msg('m2', minuteOffset: 2, sender: bob),
        ],
      );
      addTearDown(controller.dispose);

      var listChanges = 0;
      controller.listVersion.addListener(() => listChanges++);

      controller.update(msg('m1', minuteOffset: 5, sender: alice));
      expect(controller.messages.map((m) => m.id), ['m2', 'm1']);
      expect(listChanges, 1);

      controller.update(msg('m1', minuteOffset: 5, sender: bob));
      expect(listChanges, 2);
    });

    test('returns false for missing message ID or identical value', () {
      final initial = msg('m1');
      final controller = ChatController(initialMessages: [initial]);
      addTearDown(controller.dispose);

      expect(controller.update(msg('missing')), isFalse);
      expect(controller.update(initial), isFalse);
    });
  });

  group('ChatController remove, prepend & replaceAll', () {
    test('remove updates indices and clears removed unread anchor', () {
      final controller = ChatController(
        initialMessages: [
          msg('m1', minuteOffset: 1),
          msg('m2', minuteOffset: 2),
          msg('m3', minuteOffset: 3),
        ],
        firstUnreadMessageId: 'm2',
      );
      addTearDown(controller.dispose);

      expect(controller.remove('missing'), isFalse);
      expect(controller.remove('m2'), isTrue);
      expect(controller.messages.map((m) => m.id), ['m1', 'm3']);
      expect(controller.byId('m3')?.id, 'm3');
      expect(controller.firstUnreadMessageId, isNull);
      expect(controller.listenableFor('m2'), isNull);
    });

    test(
      'prepend deduplicates, merges chronologically, and updates existing',
      () {
        final controller = ChatController(
          initialMessages: [
            msg('m3', minuteOffset: 3, status: ChatMessageStatus.sending),
            msg('m4', minuteOffset: 4),
          ],
          hasMoreOlder: true,
        );
        addTearDown(controller.dispose);

        final item3 = controller.listenableFor('m3')!;
        var item3Changes = 0;
        item3.addListener(() => item3Changes++);

        final added = controller.prepend([
          msg('m2', minuteOffset: 2),
          msg('m1', minuteOffset: 1),
          msg('m1', minuteOffset: 1, status: ChatMessageStatus.read),
          msg('m3', minuteOffset: 3, status: ChatMessageStatus.delivered),
        ], hasMoreOlder: false);

        expect(added, 2);
        expect(controller.messages.map((m) => m.id), ['m1', 'm2', 'm3', 'm4']);
        expect(controller.byId('m1')?.status, ChatMessageStatus.read);
        expect(controller.byId('m3')?.status, ChatMessageStatus.delivered);
        expect(controller.hasMoreOlder, isFalse);
        expect(item3Changes, 1);
      },
    );

    test('replaceAll swaps messages and clears dangling unread anchor', () {
      final controller = ChatController(
        initialMessages: [msg('m1'), msg('m2', minuteOffset: 1)],
        firstUnreadMessageId: 'm1',
      );
      addTearDown(controller.dispose);

      controller.replaceAll([msg('m10', minuteOffset: 10)], hasMoreOlder: true);

      expect(controller.messages.map((m) => m.id), ['m10']);
      expect(controller.hasMoreOlder, isTrue);
      expect(controller.firstUnreadMessageId, isNull);
      expect(controller.listenableFor('m1'), isNull);
    });
  });

  group('ChatController view state & dispose safety', () {
    test('updates loadState, offline, pagination, unread, and draft', () {
      final controller = ChatController();
      addTearDown(controller.dispose);

      const err = ChatFailure(message: 'Unable to load');
      controller.setLoadState(ChatLoadState.error, error: err);
      expect(controller.loadState, ChatLoadState.error);
      expect(controller.error, err);

      controller.setLoadState(ChatLoadState.ready);
      expect(controller.error, isNull);

      controller
        ..setOffline(true)
        ..setLoadingOlder(true)
        ..setHasMoreOlder(true)
        ..setLoadOlderError(err)
        ..setFirstUnreadMessageId('m1')
        ..setDraft('draft text');

      expect(controller.isOffline, isTrue);
      expect(controller.isLoadingOlder, isTrue);
      expect(controller.hasMoreOlder, isTrue);
      expect(controller.loadOlderError, err);
      expect(controller.firstUnreadMessageId, 'm1');
      expect(controller.draft, 'draft text');

      controller
        ..clearUnreadDivider()
        ..clearDraft();
      expect(controller.firstUnreadMessageId, isNull);
      expect(controller.draft, isEmpty);
    });

    test(
      'all operations are safe no-ops after dispose and dispose is idempotent',
      () {
        final controller = ChatController(initialMessages: [msg('m1')]);
        controller.listenableFor('m1');
        controller.dispose();
        controller.dispose();

        expect(controller.isDisposed, isTrue);
        expect(controller.insert(msg('m2', minuteOffset: 1)), isFalse);
        expect(controller.update(msg('m1', text: 'after')), isFalse);
        expect(controller.remove('m1'), isFalse);
        expect(controller.prepend([msg('m0', minuteOffset: -1)]), 0);
        expect(controller.listenableFor('m1'), isNull);

        controller
          ..replaceAll([msg('m9')])
          ..setLoadState(ChatLoadState.loading)
          ..setLoadingOlder(true)
          ..setHasMoreOlder(true)
          ..setLoadOlderError(const ChatFailure(message: 'err'))
          ..setOffline(true)
          ..setFirstUnreadMessageId('m1')
          ..setDraft('ignored');

        expect(controller.length, 1);
      },
    );
  });
}
