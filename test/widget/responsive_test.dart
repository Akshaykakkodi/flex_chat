import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const widths = <double>[320, 600, 1024, 1440];
  const alice = ChatUser(id: 'alice', displayName: 'Alice');
  const me = ChatUser(id: 'me', displayName: 'Me');
  final now = DateTime(2026, 12, 23, 11, 30);

  for (final width in widths) {
    testWidgets(
      'renders cleanly at ${width.toInt()} px and caps bubble width',
      (tester) async {
        final theme = ChatTheme.light();
        final controller = ChatController(
          isOffline: true,
          firstUnreadMessageId: 'm2',
          initialMessages: [
            TextChatMessage(
              id: 'm1',
              sender: alice,
              createdAt: now,
              text: 'A very long message designed to verify wrapping and bubble width capping across phone, tablet, and desktop layouts.',
            ),
            TextChatMessage(
              id: 'm2',
              sender: me,
              createdAt: now.add(const Duration(minutes: 1)),
              text: 'Reply failed to send right now',
              status: ChatMessageStatus.failed,
              failure: const ChatFailure(message: 'No connection'),
            ),
          ],
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: width,
                  height: 720,
                  child: ChatView(
                    controller: controller,
                    currentUserId: 'me',
                    theme: theme,
                    onSend: (_) {},
                    onRetry: (_) {},
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);

        // Verify bubble width is capped on wide screens.
        final messageTextRect = tester.getRect(
          find.textContaining('A very long message designed'),
        );
        expect(messageTextRect.width, lessThanOrEqualTo(theme.maxBubbleWidth));
      },
    );
  }

  testWidgets('handles 200% text scaling and keyboard inset without overflow', (
    tester,
  ) async {
    final controller = ChatController(
      isOffline: true,
      initialMessages: [
        TextChatMessage(
          id: 'm1',
          sender: alice,
          createdAt: now,
          text: 'Checking 200% text scale readability!',
        ),
        TextChatMessage(
          id: 'm2',
          sender: me,
          createdAt: now.add(const Duration(minutes: 1)),
          text: 'Sending at large scale',
          status: ChatMessageStatus.failed,
          failure: const ChatFailure(message: 'Please retry'),
        ),
      ],
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 568),
            textScaler: TextScaler.linear(2.0),
            viewInsets: EdgeInsets.only(bottom: 220),
          ),
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            body: SizedBox(
              width: 320,
              height: 568,
              child: ChatView(
                controller: controller,
                currentUserId: 'me',
                onSend: (_) {},
                onRetry: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
