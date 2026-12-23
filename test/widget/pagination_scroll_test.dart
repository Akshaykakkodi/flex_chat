import 'dart:async';

import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child, {Size size = const Size(400, 600)}) {
  return MaterialApp(
    home: Scaffold(
      body: SizedBox(width: size.width, height: size.height, child: child),
    ),
  );
}

List<TextChatMessage> _makeMessages(int start, int count) {
  const alice = ChatUser(id: 'alice', displayName: 'Alice');
  const me = ChatUser(id: 'me', displayName: 'Me');
  final base = DateTime(2026, 12, 23, 8, 0);
  return List<TextChatMessage>.generate(count, (i) {
    final idx = start + i;
    return TextChatMessage(
      id: 'm$idx',
      sender: idx.isEven ? alice : me,
      createdAt: base.add(Duration(minutes: idx)),
      text: 'Message number $idx',
    );
  });
}

void main() {
  testWidgets('prepending older messages preserves reading position', (
    tester,
  ) async {
    final controller = ChatController(
      initialMessages: _makeMessages(100, 40),
      hasMoreOlder: true,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: 'me')),
    );
    await tester.pumpAndSettle();

    // Scroll up into history and pick a message currently visible on screen.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();

    final visibleRows = tester
        .widgetList<MessageRow>(find.byType(MessageRow))
        .toList();
    expect(visibleRows, isNotEmpty);
    final targetId = visibleRows[visibleRows.length ~/ 2].messageId;
    final targetFinder = find.byKey(ValueKey<String>(targetId));
    expect(targetFinder, findsOneWidget);
    final beforeY = tester.getTopLeft(targetFinder).dy;

    controller.prepend(_makeMessages(50, 50), hasMoreOlder: false);
    await tester.pumpAndSettle();

    final afterY = tester.getTopLeft(targetFinder).dy;
    expect(afterY, closeTo(beforeY, 0.01));
  });

  testWidgets(
    'incoming message while scrolled up preserves position and shows badge',
    (tester) async {
      final controller = ChatController(initialMessages: _makeMessages(0, 40));
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(ChatView(controller: controller, currentUserId: 'me')),
      );
      await tester.pumpAndSettle();

      // Scroll up away from bottom.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 700));
      await tester.pumpAndSettle();

      expect(find.byType(JumpToLatestButton), findsOneWidget);
      final visibleRows = tester
          .widgetList<MessageRow>(find.byType(MessageRow))
          .toList();
      expect(visibleRows, isNotEmpty);
      final targetId = visibleRows[visibleRows.length ~/ 2].messageId;
      final visibleBefore = find.byKey(ValueKey<String>(targetId));
      expect(visibleBefore, findsOneWidget);
      final beforeY = tester.getTopLeft(visibleBefore).dy;

      // Insert a brand-new incoming message while user reads older history.
      controller.insert(
        TextChatMessage(
          id: 'm999',
          sender: const ChatUser(id: 'alice', displayName: 'Alice'),
          createdAt: DateTime(2026, 12, 23, 20, 0),
          text: 'Brand new incoming',
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(visibleBefore).dy, closeTo(beforeY, 0.01));
      expect(find.text('1'), findsOneWidget);

      // Tap Jump to latest -> jumps to newest message.
      await tester.tap(find.byType(JumpToLatestButton));
      await tester.pumpAndSettle();

      expect(find.text('Brand new incoming'), findsOneWidget);
    },
  );

  testWidgets('follows new messages when at bottom and jumps on user send', (
    tester,
  ) async {
    final controller = ChatController(initialMessages: _makeMessages(0, 30));
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onSend: (draft) {
            controller.insert(
              TextChatMessage(
                id: 'sent-${draft.clientId}',
                sender: const ChatUser(id: 'me', displayName: 'Me'),
                createdAt: DateTime(2026, 12, 23, 21, 0),
                text: draft.text,
                status: ChatMessageStatus.sending,
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // At bottom: new incoming message appears immediately.
    controller.insert(
      TextChatMessage(
        id: 'live-1',
        sender: const ChatUser(id: 'alice', displayName: 'Alice'),
        createdAt: DateTime(2026, 12, 23, 20, 0),
        text: 'Live message at bottom',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Live message at bottom'), findsOneWidget);

    // Scroll up, then send a message -> jumps back to bottom showing sent text.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 600));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Jumping back!');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Jumping back!'), findsOneWidget);
  });

  testWidgets(
    'prevents repeated onLoadOlder calls and shows inline retry on failure',
    (tester) async {
      var calls = 0;
      ChatErrorSource? reportedSource;
      final completer = Completer<void>();

      final controller = ChatController(
        initialMessages: _makeMessages(10, 5),
        hasMoreOlder: true,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: 'me',
            loadOlderThreshold: 500,
            onError: (_, _, source) => reportedSource = source,
            onLoadOlder: () {
              calls++;
              if (calls == 1) {
                return completer.future;
              }
              controller.prepend(_makeMessages(0, 10), hasMoreOlder: false);
            },
          ),
        ),
      );
      await tester.pump();

      // Scroll toward oldest edge multiple times while first request is pending.
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 200));
      await tester.pump();
      await tester.drag(find.byType(CustomScrollView), const Offset(0, 200));
      await tester.pump();
      expect(calls, 1);

      // Fail first load: keeps existing messages and shows inline retry.
      completer.completeError(Exception('secret pagination failure'));
      await tester.pumpAndSettle();

      expect(reportedSource, ChatErrorSource.loadOlder);
      expect(find.text('Message number 14'), findsOneWidget);
      expect(find.text('Could not load older messages.'), findsOneWidget);
      expect(find.textContaining('secret pagination failure'), findsNothing);

      // Tap inline retry -> succeeds and clears error.
      await tester.tap(find.widgetWithText(TextButton, 'Retry'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(controller.length, 15);
      expect(find.text('Could not load older messages.'), findsNothing);
    },
  );

  testWidgets('renders unread divider above firstUnreadMessageId', (
    tester,
  ) async {
    final controller = ChatController(
      initialMessages: _makeMessages(0, 4),
      firstUnreadMessageId: 'm2',
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: 'me')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(UnreadDivider), findsOneWidget);
    expect(find.text('New messages'), findsOneWidget);
  });
}
