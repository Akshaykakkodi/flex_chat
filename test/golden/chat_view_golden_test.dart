import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

ChatController _sampleConversation({
  bool isOffline = false,
  ChatLoadState loadState = ChatLoadState.ready,
  ChatFailure? error,
  ChatFailure? loadOlderError,
  String? firstUnreadMessageId = 'm4',
}) {
  const alice = ChatUser(id: 'alice', displayName: 'Alice Nair');
  const me = ChatUser(id: 'me', displayName: 'Me');
  final base = DateTime(2026, 12, 23, 9, 30);

  final messages = loadState == ChatLoadState.ready
      ? <ChatMessage>[
          TextChatMessage(
            id: 'm1',
            sender: alice,
            createdAt: base.subtract(const Duration(days: 1)),
            text: 'Yesterday update looks solid.',
          ),
          TextChatMessage(
            id: 'm2',
            sender: alice,
            createdAt: base,
            text: 'Hi! Ready for the release check?',
          ),
          TextChatMessage(
            id: 'm3',
            sender: alice,
            createdAt: base.add(const Duration(minutes: 1)),
            text: 'Tests pass on mobile and web.',
          ),
          SystemChatMessage(
            id: 's1',
            sender: alice,
            createdAt: base.add(const Duration(minutes: 2)),
            text: 'Release checklist shared',
          ),
          TextChatMessage(
            id: 'm4',
            sender: me,
            createdAt: base.add(const Duration(minutes: 4)),
            text: 'On it! Checking dark mode now.',
            status: ChatMessageStatus.read,
          ),
          TextChatMessage(
            id: 'm5',
            sender: me,
            createdAt: base.add(const Duration(minutes: 5)),
            text: 'Sending status preview…',
            status: ChatMessageStatus.sending,
          ),
          TextChatMessage(
            id: 'm6',
            sender: me,
            createdAt: base.add(const Duration(minutes: 6)),
            text: 'Could not upload earlier note',
            status: ChatMessageStatus.failed,
            failure: const ChatFailure(message: 'Network unavailable'),
          ),
        ]
      : const <ChatMessage>[];

  final controller = ChatController(
    initialMessages: messages,
    loadState: loadState,
    isOffline: isOffline,
    error: error,
    firstUnreadMessageId: loadState == ChatLoadState.ready
        ? firstUnreadMessageId
        : null,
  );
  if (loadOlderError != null) {
    controller.setLoadOlderError(loadOlderError);
  }
  return controller;
}

Widget _goldenHost({
  required ChatController controller,
  required bool isDark,
  required double width,
  double height = 720,
}) {
  final chatTheme = isDark ? ChatTheme.dark() : ChatTheme.light();
  final base = isDark
      ? ThemeData.dark(useMaterial3: true)
      : ThemeData.light(useMaterial3: true);

  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: base.copyWith(extensions: [chatTheme]),
    home: Scaffold(
      body: SizedBox(
        width: width,
        height: height,
        child: ChatView(
          controller: controller,
          currentUserId: 'me',
          onSend: (_) {},
          onRetry: (_) {},
          onReload: () {},
          onLoadOlder: () {},
          dateFormatter: (_, dt) => dt.day == 22 ? 'Yesterday' : 'Today',
          timeFormatter: (_, dt) {
            final hour = dt.hour.toString().padLeft(2, '0');
            final min = dt.minute.toString().padLeft(2, '0');
            return '$hour:$min';
          },
        ),
      ),
    ),
  );
}

Future<void> _pumpGolden(
  WidgetTester tester, {
  required String name,
  required ChatController controller,
  required bool isDark,
  required double width,
  double height = 720,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    _goldenHost(
      controller: controller,
      isDark: isDark,
      width: width,
      height: height,
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));

  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('goldens/$name.png'),
  );
}

void main() {
  for (final width in <double>[320, 600, 1024, 1440]) {
    for (final isDark in <bool>[false, true]) {
      final mode = isDark ? 'dark' : 'light';
      testWidgets('golden ready $mode ${width.toInt()}px', (tester) async {
        final controller = _sampleConversation(
          isOffline: width == 320,
          loadOlderError: width == 320
              ? const ChatFailure(message: 'Could not load older messages.')
              : null,
        );
        addTearDown(controller.dispose);

        await _pumpGolden(
          tester,
          name: 'ready_${mode}_${width.toInt()}',
          controller: controller,
          isDark: isDark,
          width: width,
        );
      });
    }
  }

  for (final isDark in <bool>[false, true]) {
    final mode = isDark ? 'dark' : 'light';

    testWidgets('golden loading $mode', (tester) async {
      final controller = ChatController(loadState: ChatLoadState.loading);
      addTearDown(controller.dispose);
      await _pumpGolden(
        tester,
        name: 'state_loading_$mode',
        controller: controller,
        isDark: isDark,
        width: 360,
        height: 640,
      );
    });

    testWidgets('golden empty $mode', (tester) async {
      final controller = ChatController(loadState: ChatLoadState.ready);
      addTearDown(controller.dispose);
      await _pumpGolden(
        tester,
        name: 'state_empty_$mode',
        controller: controller,
        isDark: isDark,
        width: 360,
        height: 640,
      );
    });

    testWidgets('golden error $mode', (tester) async {
      final controller = ChatController(
        loadState: ChatLoadState.error,
        error: const ChatFailure(message: 'Unable to reach chat service.'),
      );
      addTearDown(controller.dispose);
      await _pumpGolden(
        tester,
        name: 'state_error_$mode',
        controller: controller,
        isDark: isDark,
        width: 360,
        height: 640,
      );
    });

    testWidgets('golden offline $mode', (tester) async {
      final controller = _sampleConversation(isOffline: true);
      addTearDown(controller.dispose);
      await _pumpGolden(
        tester,
        name: 'state_offline_$mode',
        controller: controller,
        isDark: isDark,
        width: 360,
        height: 640,
      );
    });

    testWidgets('golden replies edit delete $mode', (tester) async {
      const alice = ChatUser(id: 'alice', displayName: 'Alice Nair');
      const me = ChatUser(id: 'me', displayName: 'Me');
      final base = DateTime(2026, 12, 24, 10, 0);
      final m1 = TextChatMessage(
        id: 'm1',
        sender: alice,
        createdAt: base,
        text: 'Can we move the review to 4 PM?',
      );
      final m2 = TextChatMessage(
        id: 'm2',
        sender: me,
        createdAt: base.add(const Duration(minutes: 1)),
        text: 'Yes, 4 PM works for me!',
        status: ChatMessageStatus.read,
        isEdited: true,
        editedAt: base.add(const Duration(minutes: 2)),
        replyTo: const ChatReplyReference(
          messageId: 'm1',
          senderName: 'Alice Nair',
          previewText: 'Can we move the review to 4 PM?',
        ),
      );
      final m3 = TextChatMessage(
        id: 'm3',
        sender: alice,
        createdAt: base.add(const Duration(minutes: 3)),
        text: 'Removed text',
        isDeleted: true,
      );
      final controller = ChatController(initialMessages: [m1, m2, m3]);
      controller.startEditing(m2);
      addTearDown(controller.dispose);

      await _pumpGolden(
        tester,
        name: 'state_replies_edit_delete_$mode',
        controller: controller,
        isDark: isDark,
        width: 360,
        height: 640,
      );
    });
  }
}
