import 'dart:async';

import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(
  Widget child, {
  TextDirection textDirection = TextDirection.ltr,
  bool disableAnimations = false,
  Size size = const Size(400, 640),
}) {
  return MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(size: size, disableAnimations: disableAnimations),
      child: Directionality(
        textDirection: textDirection,
        child: Scaffold(
          body: SizedBox(width: size.width, height: size.height, child: child),
        ),
      ),
    ),
  );
}

Future<void> _swipe(WidgetTester tester, Offset start, Offset delta) async {
  final gesture = await tester.startGesture(start);
  const steps = 6;
  final stepDelta = delta / steps.toDouble();
  for (var i = 0; i < steps; i++) {
    await gesture.moveBy(stepDelta);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

void main() {
  const alice = ChatUser(id: 'alice', displayName: 'Alice');
  const me = ChatUser(id: 'me', displayName: 'Me');
  final base = DateTime(2026, 12, 24, 9, 0);

  testWidgets('swipe right in LTR selects reply and attaches it to ChatDraft', (
    tester,
  ) async {
    final sent = <ChatDraft>[];
    final controller = ChatController(
      initialMessages: [
        TextChatMessage(
          id: 'm1',
          sender: alice,
          createdAt: base,
          text: 'Coffee later?',
        ),
      ],
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: 'me', onSend: sent.add),
      ),
    );
    await tester.pumpAndSettle();

    // Drag right starting away from the 24 px system-back edge.
    await _swipe(
      tester,
      tester.getCenter(find.text('Coffee later?')),
      const Offset(90, 0),
    );

    expect(find.byType(ReplyPreviewBar), findsOneWidget);
    expect(find.text('Replying to Alice'), findsOneWidget);
    expect(controller.replyTo?.messageId, 'm1');

    await tester.enterText(find.byType(TextField), 'Yes, 3 PM!');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(sent.length, 1);
    expect(sent.first.replyTo?.messageId, 'm1');
    expect(sent.first.replyTo?.previewText, 'Coffee later?');
    expect(controller.replyTo, isNull);
    expect(find.byType(ReplyPreviewBar), findsNothing);
  });

  testWidgets('swipe-to-reply mirrors in RTL and ignores edge-back drags', (
    tester,
  ) async {
    final controller = ChatController(
      initialMessages: [
        TextChatMessage(
          id: 'm1',
          sender: alice,
          createdAt: base,
          text: 'مرحبا بك',
        ),
      ],
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: 'me', onSend: (_) {}),
        textDirection: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();

    final center = tester.getCenter(find.text('مرحبا بك'));

    // Edge drag (near x=400) must be ignored for system back gesture.
    await _swipe(tester, Offset(392, center.dy), const Offset(-90, 0));
    expect(controller.replyTo, isNull);

    // Wrong direction (drag right in RTL) must not trigger reply.
    await _swipe(tester, center, const Offset(90, 0));
    expect(controller.replyTo, isNull);

    // Drag left (start -> end in RTL) triggers reply!
    await _swipe(tester, center, const Offset(-90, 0));
    expect(controller.replyTo?.messageId, 'm1');

    // Cancel clears reply target (48 dp target).
    final cancelBtn = find.byTooltip('Cancel');
    expect(tester.getSize(cancelBtn).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(cancelBtn).height, greaterThanOrEqualTo(48));
    await tester.tap(cancelBtn);
    await tester.pumpAndSettle();
    expect(controller.replyTo, isNull);
  });

  testWidgets(
    'disables swipe-to-reply for sending, failed, deleted, and system messages',
    (tester) async {
      final controller = ChatController(
        initialMessages: [
          TextChatMessage(
            id: 'sending',
            sender: me,
            createdAt: base,
            text: 'Sending text',
            status: ChatMessageStatus.sending,
          ),
          TextChatMessage(
            id: 'failed',
            sender: me,
            createdAt: base.add(const Duration(minutes: 1)),
            text: 'Failed text',
            status: ChatMessageStatus.failed,
          ),
          TextChatMessage(
            id: 'deleted',
            sender: alice,
            createdAt: base.add(const Duration(minutes: 2)),
            text: 'Hidden text',
            isDeleted: true,
          ),
          SystemChatMessage(
            id: 'sys',
            sender: alice,
            createdAt: base.add(const Duration(minutes: 3)),
            text: 'System notice',
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(ChatView(controller: controller, currentUserId: 'me')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SwipeToReply), findsNothing);
    },
  );

  testWidgets('keeps draft and replyTo when onSend throws and across remount', (
    tester,
  ) async {
    const ref = ChatReplyReference(
      messageId: 'm1',
      senderName: 'Alice',
      previewText: 'Original',
    );
    final controller = ChatController(
      initialMessages: [
        TextChatMessage(
          id: 'm1',
          sender: alice,
          createdAt: base,
          text: 'Original',
        ),
      ],
      initialDraft: 'My reply',
      initialReplyTo: ref,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onSend: (_) => throw Exception('offline'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(controller.draft, 'My reply');
    expect(controller.replyTo, ref);
    expect(find.byType(ReplyPreviewBar), findsOneWidget);

    // Remount with same controller -> draft & replyTo retained.
    await tester.pumpWidget(_wrap(const SizedBox.shrink()));
    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: 'me')),
    );
    await tester.pumpAndSettle();
    expect(find.text('My reply'), findsOneWidget);
    expect(find.byType(ReplyPreviewBar), findsOneWidget);
  });

  testWidgets('tapping quote scrolls to original and highlights it', (
    tester,
  ) async {
    final messages = List<ChatMessage>.generate(35, (i) {
      final isReply = i == 34;
      return TextChatMessage(
        id: 'm$i',
        sender: i.isEven ? alice : me,
        createdAt: base.add(Duration(minutes: i)),
        text: isReply ? 'Answering message 0' : 'History item $i',
        replyTo: isReply
            ? const ChatReplyReference(
                messageId: 'm0',
                senderName: 'Alice',
                previewText: 'History item 0',
              )
            : null,
      );
    });

    final controller = ChatController(initialMessages: messages);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: 'me'),
        disableAnimations: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('m0')), findsNothing);

    await tester.tap(find.byType(ReplyQuote));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('m0')), findsOneWidget);

    // Let highlight timer finish so no pending timer remains.
    await tester.pump(const Duration(milliseconds: 1600));
  });

  testWidgets(
    'fetches unloaded original via onRequestMessage and handles unavailable/errors',
    (tester) async {
      final completer = Completer<ChatMessage?>();
      final sources = <ChatErrorSource>[];
      var callCount = 0;

      final controller = ChatController(
        initialMessages: [
          TextChatMessage(
            id: 'r1',
            sender: me,
            createdAt: base,
            text: 'See older note',
            replyTo: const ChatReplyReference(
              messageId: 'missing-1',
              senderName: 'Alice',
              previewText: 'Snapshot preview',
            ),
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: 'me',
            onError: (_, _, s) => sources.add(s),
            onRequestMessage: (id) {
              callCount++;
              if (callCount == 1) return completer.future;
              throw StateError('boom');
            },
          ),
          disableAnimations: true,
        ),
      );
      await tester.pumpAndSettle();

      // Tap quote -> loading indicator appears.
      await tester.tap(find.byType(ReplyQuote));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Returns null -> shows safe unavailable state.
      completer.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('Original message unavailable'), findsOneWidget);

      // Tap again -> throws -> caught and reported via onError.
      await tester.tap(find.byType(ReplyQuote));
      await tester.pumpAndSettle();
      expect(sources, [ChatErrorSource.requestMessage]);
      expect(find.textContaining('boom'), findsNothing);
      expect(find.text('Original message unavailable'), findsOneWidget);
    },
  );

  testWidgets('quote reflects live edited and deleted state of original', (
    tester,
  ) async {
    final original = TextChatMessage(
      id: 'm1',
      sender: alice,
      createdAt: base,
      text: 'Initial quote text',
    );
    final reply = TextChatMessage(
      id: 'm2',
      sender: me,
      createdAt: base.add(const Duration(minutes: 1)),
      text: 'Got it!',
      replyTo: const ChatReplyReference(
        messageId: 'm1',
        senderName: 'Alice',
        previewText: 'Initial quote text',
      ),
    );
    final controller = ChatController(initialMessages: [original, reply]);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: 'me')),
    );
    await tester.pumpAndSettle();

    controller.update(
      original.copyWith(
        text: 'Updated quote text',
        isEdited: true,
        revision: 1,
      ),
    );
    await tester.pump();
    expect(find.text('Updated quote text'), findsNWidgets(2));
    expect(find.text('(Edited)'), findsOneWidget);

    controller.update(original.copyWith(isDeleted: true, revision: 2));
    await tester.pump();
    expect(find.text('This message was deleted'), findsNWidgets(2));
  });
}
