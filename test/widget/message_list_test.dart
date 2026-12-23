import 'package:flex_chat/flex_chat.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

final class _CustomPollMessage extends ChatMessage {
  const _CustomPollMessage({
    required super.id,
    required super.sender,
    required super.createdAt,
    required this.question,
  });

  final String question;

  @override
  bool get isGroupable => false;

  @override
  String get semanticText => question;
}

final class _UnknownCustomMessage extends ChatMessage {
  const _UnknownCustomMessage({
    required super.id,
    required super.sender,
    required super.createdAt,
  });
}

Widget _wrap(Widget child, {ThemeData? theme}) {
  return MaterialApp(
    theme: theme ?? ThemeData.light(useMaterial3: true),
    home: Scaffold(body: child),
  );
}

void main() {
  const me = ChatUser(id: 'me', displayName: 'Me');
  const alice = ChatUser(id: 'alice', displayName: 'Alice');
  final today = DateTime(2026, 12, 23, 10, 0);

  TextChatMessage msg(
    String id, {
    ChatUser sender = alice,
    int minuteOffset = 0,
    String text = 'Hello',
    ChatMessageStatus status = ChatMessageStatus.sent,
    ChatFailure? failure,
    int dayOffset = 0,
  }) {
    return TextChatMessage(
      id: id,
      sender: sender,
      createdAt: today.add(Duration(days: dayOffset, minutes: minuteOffset)),
      text: text,
      status: status,
      failure: failure,
    );
  }

  testWidgets('groups consecutive messages and shows date separator', (
    tester,
  ) async {
    final controller = ChatController(
      initialMessages: [
        msg('m1', dayOffset: -1, text: 'Yesterday hi'),
        msg('m2', minuteOffset: 0, text: 'First in group'),
        msg('m3', minuteOffset: 2, text: 'Second in group'),
        SystemChatMessage(
          id: 's1',
          sender: alice,
          createdAt: today.add(const Duration(minutes: 3)),
          text: 'Alice pinned a note',
        ),
      ],
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: me.id)),
    );

    expect(find.byType(DateSeparator), findsNWidgets(2));
    expect(find.text('Alice pinned a note'), findsOneWidget);
    // Only the last incoming bubble in the 2-message group renders Alice's avatar.
    expect(find.byType(CircleAvatar), findsNWidgets(2));
  });

  testWidgets('shows icon and readable label for all 5 delivery states', (
    tester,
  ) async {
    ChatMessage? retried;
    final controller = ChatController(
      initialMessages: [
        msg(
          '1',
          sender: me,
          minuteOffset: 0,
          status: ChatMessageStatus.sending,
        ),
        msg('2', sender: me, minuteOffset: 10, status: ChatMessageStatus.sent),
        msg(
          '3',
          sender: me,
          minuteOffset: 20,
          status: ChatMessageStatus.delivered,
        ),
        msg('4', sender: me, minuteOffset: 30, status: ChatMessageStatus.read),
        msg(
          '5',
          sender: me,
          minuteOffset: 40,
          status: ChatMessageStatus.failed,
          failure: const ChatFailure(message: 'Network unavailable'),
        ),
      ],
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        SizedBox(
          height: 900,
          child: ChatView(
            controller: controller,
            currentUserId: me.id,
            onRetry: (m) => retried = m,
          ),
        ),
      ),
    );

    expect(find.text('Sending'), findsOneWidget);
    expect(find.byIcon(Icons.schedule), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(find.text('Delivered'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
    expect(find.byIcon(Icons.done_all), findsNWidgets(2));
    expect(find.text('Failed'), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Network unavailable'), findsOneWidget);

    final retryButton = find.widgetWithText(TextButton, 'Retry');
    expect(retryButton, findsOneWidget);
    final size = tester.getSize(retryButton);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));

    await tester.tap(retryButton);
    await tester.pump();
    expect(retried?.id, '5');
  });

  testWidgets('status update rebuilds only the changed message row', (
    tester,
  ) async {
    final buildCounts = <String, int>{};
    final controller = ChatController(
      initialMessages: [
        msg(
          'm1',
          sender: me,
          minuteOffset: 0,
          status: ChatMessageStatus.sending,
        ),
        msg(
          'm2',
          sender: me,
          minuteOffset: 10,
          status: ChatMessageStatus.delivered,
        ),
      ],
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: me.id,
          bubbleBuilder: (context, message, viewContext, child) {
            buildCounts[message.id] = (buildCounts[message.id] ?? 0) + 1;
            return child;
          },
        ),
      ),
    );

    expect(buildCounts['m1'], 1);
    expect(buildCounts['m2'], 1);

    controller.update(
      msg('m1', sender: me, minuteOffset: 0, status: ChatMessageStatus.sent),
    );
    await tester.pump();

    expect(buildCounts['m1'], 2);
    expect(buildCounts['m2'], 1);
  });

  testWidgets(
    'renders custom message builder, unknown fallback, and catches builder errors',
    (tester) async {
      ChatErrorSource? reportedSource;
      final controller = ChatController(
        initialMessages: [
          _CustomPollMessage(
            id: 'p1',
            sender: alice,
            createdAt: today,
            question: 'Lunch at 1 PM?',
          ),
          _UnknownCustomMessage(
            id: 'u1',
            sender: alice,
            createdAt: today.add(const Duration(minutes: 1)),
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: me.id,
            messageBuilders: {
              _CustomPollMessage: (_, message, _) =>
                  Text('POLL: ${(message as _CustomPollMessage).question}'),
            },
            onError: (_, _, source) => reportedSource = source,
          ),
        ),
      );

      expect(find.text('POLL: Lunch at 1 PM?'), findsOneWidget);
      expect(find.text('Unsupported message type'), findsOneWidget);
      expect(reportedSource, isNull);

      // Now verify a throwing custom builder is safely caught and reported.
      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: me.id,
            messageBuilders: {
              _CustomPollMessage: (_, _, _) =>
                  throw StateError('secret builder boom'),
            },
            onError: (_, _, source) => reportedSource = source,
          ),
        ),
      );

      expect(reportedSource, ChatErrorSource.builder);
      expect(find.textContaining('secret builder boom'), findsNothing);
      expect(find.text('Unsupported message type'), findsNWidgets(2));
    },
  );

  testWidgets('supports ChatTheme ThemeExtension light, dark, and lerp', (
    tester,
  ) async {
    final light = ChatTheme.light();
    final dark = ChatTheme.dark();
    final mid = light.lerp(dark, 0.5);
    expect(mid.backgroundColor, isNot(light.backgroundColor));
    expect(mid.backgroundColor, isNot(dark.backgroundColor));

    final controller = ChatController(initialMessages: [msg('m1')]);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: me.id),
        theme: ThemeData.dark(useMaterial3: true).copyWith(extensions: [dark]),
      ),
    );
    expect(find.text('Hello'), findsOneWidget);
  });

  testWidgets('ChatView never disposes host ChatController on unmount', (
    tester,
  ) async {
    final controller = ChatController(initialMessages: [msg('m1')]);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: me.id)),
    );
    await tester.pumpWidget(_wrap(const SizedBox.shrink()));

    expect(controller.isDisposed, isFalse);
  });
}
