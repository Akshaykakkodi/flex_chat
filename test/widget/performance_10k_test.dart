import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('10,000 messages build lazily and update only the changed row', (
    tester,
  ) async {
    const alice = ChatUser(id: 'alice', displayName: 'Alice');
    const me = ChatUser(id: 'me', displayName: 'Me');
    final start = DateTime(2026, 12, 1, 0, 0);

    final messages = List<TextChatMessage>.generate(10000, (i) {
      return TextChatMessage(
        id: 'm$i',
        sender: i.isEven ? alice : me,
        createdAt: start.add(Duration(seconds: i * 15)),
        text: 'Message #$i',
        status: ChatMessageStatus.sent,
      );
    });

    final controller = ChatController(initialMessages: messages);
    addTearDown(controller.dispose);

    var totalBubbleBuilds = 0;
    final perItemBuilds = <String, int>{};

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 800,
            child: ChatView(
              controller: controller,
              currentUserId: 'me',
              bubbleBuilder: (context, message, _, child) {
                totalBubbleBuilds++;
                perItemBuilds[message.id] =
                    (perItemBuilds[message.id] ?? 0) + 1;
                return child;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Only visible + cacheExtent rows should be built, far below 10,000.
    expect(totalBubbleBuilds, lessThan(60));
    expect(find.text('Message #9999'), findsOneWidget);
    expect(find.text('Message #0'), findsNothing);

    final beforeUpdateBuilds = totalBubbleBuilds;
    final last = messages.last.copyWith(status: ChatMessageStatus.read);
    controller.update(last);
    await tester.pump();

    expect(totalBubbleBuilds - beforeUpdateBuilds, 1);
    expect(perItemBuilds['m9999'], 2);

    // Scrolling through history works without exceptions.
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 1200));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
