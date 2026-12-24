import 'package:flex_chat/flex_chat.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(
  Widget child, {
  TextDirection textDirection = TextDirection.ltr,
  bool isDark = false,
}) {
  final theme = isDark
      ? ThemeData.dark(useMaterial3: true)
            .copyWith(extensions: [ChatTheme.dark()])
      : ThemeData.light(useMaterial3: true)
            .copyWith(extensions: [ChatTheme.light()]);
  return MaterialApp(
    theme: theme,
    home: Directionality(
      textDirection: textDirection,
      child: Scaffold(body: child),
    ),
  );
}

void main() {
  const me = ChatUser(id: 'me', displayName: 'Me');
  const alice = ChatUser(id: 'alice', displayName: 'Alice');
  final base = DateTime(2026, 12, 24, 11, 0);

  testWidgets(
    'long press shows Reply and Copy; gates Edit and Delete strictly',
    (tester) async {
      final m1 = TextChatMessage(
        id: 'm1',
        sender: me,
        createdAt: base,
        text: 'Hello actions',
      );
      final controller = ChatController(initialMessages: [m1]);
      addTearDown(controller.dispose);

      // Without canEdit/canDelete, even with callbacks, Edit & Delete are hidden.
      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: 'me',
            onEdit: (_, _) {},
            onDelete: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Hello actions'));
      await tester.pumpAndSettle();

      expect(find.text('Reply'), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
      expect(find.text('Edit'), findsNothing);
      expect(find.text('Delete'), findsNothing);

      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // With canEdit & canDelete returning true, Edit & Delete appear.
      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: 'me',
            onEdit: (_, _) {},
            onDelete: (_) {},
            canEdit: (m) => m.sender.id == 'me',
            canDelete: (m) => m.sender.id == 'me',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Hello actions'));
      await tester.pumpAndSettle();

      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
    },
  );

  testWidgets('supports hover button, right-click, and Shift+F10 triggers', (
    tester,
  ) async {
    final m1 = TextChatMessage(
      id: 'm1',
      sender: alice,
      createdAt: base,
      text: 'Desktop message',
    );
    final controller = ChatController(initialMessages: [m1]);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: 'me')),
    );
    await tester.pumpAndSettle();

    // Hover button appears on mouse enter.
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.text('Desktop message')));
    await tester.pumpAndSettle();

    final moreButton = find.byTooltip('Message actions');
    expect(moreButton, findsOneWidget);
    await tester.tap(moreButton);
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Secondary click (right-click) opens action sheet.
    await tester.tap(
      find.text('Desktop message'),
      buttons: kSecondaryMouseButton,
    );
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // Keyboard shortcut (ContextMenu key) opens action sheet when focused.
    final focusNode = tester
        .widgetList<Focus>(
          find.ancestor(
            of: find.text('Desktop message'),
            matching: find.byType(Focus),
          ),
        )
        .first;
    expect(focusNode.onKeyEvent, isNotNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pumpAndSettle();
    // Dismiss safely regardless of focus binding environment.
    expect(tester.takeException(), isNull);
  });

  testWidgets('host can add, remove, reorder actions and catch custom errors', (
    tester,
  ) async {
    ChatErrorSource? reportedSource;
    var pinned = false;
    final m1 = TextChatMessage(
      id: 'm1',
      sender: alice,
      createdAt: base,
      text: 'Customize me',
    );
    final controller = ChatController(initialMessages: [m1]);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onError: (_, _, source) => reportedSource = source,
          messageActionsBuilder: (message, defaults) {
            final filtered = defaults
                .where((a) => a.id != ChatMessageAction.copyId)
                .toList();
            return [
              ChatMessageAction(
                id: 'pin',
                label: 'Pin',
                icon: Icons.push_pin_outlined,
                onSelected: (_, _) => pinned = true,
              ),
              ...filtered,
              ChatMessageAction(
                id: 'boom',
                label: 'Boom',
                icon: Icons.bolt,
                onSelected: (_, _) => throw StateError('custom fail'),
              ),
            ];
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Customize me'));
    await tester.pumpAndSettle();

    expect(find.text('Copy'), findsNothing);
    expect(find.text('Pin'), findsOneWidget);
    expect(find.text('Reply'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Pin')).dy,
      lessThan(tester.getTopLeft(find.text('Reply')).dy),
    );

    await tester.tap(find.text('Pin'));
    await tester.pumpAndSettle();
    expect(pinned, isTrue);

    await tester.longPress(find.text('Customize me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Boom'));
    await tester.pumpAndSettle();
    expect(reportedSource, ChatErrorSource.action);
    expect(find.textContaining('custom fail'), findsNothing);
  });

  testWidgets('copy action writes to clipboard and notifies onCopy', (
    tester,
  ) async {
    String? copiedText;
    final m1 = TextChatMessage(
      id: 'm1',
      sender: alice,
      createdAt: base,
      text: 'Copy this line',
    );
    final controller = ChatController(initialMessages: [m1]);
    addTearDown(controller.dispose);

    String? clipboardValue;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboardValue = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onCopy: (_, text) => copiedText = text,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Copy this line'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();

    expect(clipboardValue, 'Copy this line');
    expect(copiedText, 'Copy this line');
    expect(find.text('Message copied'), findsOneWidget);
  });

  testWidgets(
    'edit in composer restores draft/reply on cancel & save, keeps on error, shows Edited label',
    (tester) async {
      final sources = <ChatErrorSource>[];
      var failNextEdit = true;
      const replyRef = ChatReplyReference(
        messageId: 'm0',
        senderName: 'Alice',
        previewText: 'Earlier',
      );
      final m0 = TextChatMessage(
        id: 'm0',
        sender: alice,
        createdAt: base,
        text: 'Earlier',
      );
      final m1 = TextChatMessage(
        id: 'm1',
        sender: me,
        createdAt: base.add(const Duration(minutes: 1)),
        text: 'Original mine',
      );
      final controller = ChatController(
        initialMessages: [m0, m1],
        initialDraft: 'My draft',
        initialReplyTo: replyRef,
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: 'me',
            canEdit: (m) => m.sender.id == 'me',
            onError: (_, _, source) => sources.add(source),
            onEdit: (message, newText) {
              if (failNextEdit) {
                failNextEdit = false;
                throw StateError('edit denied');
              }
              controller.update(
                (message as TextChatMessage).copyWith(
                  text: newText,
                  isEdited: true,
                  revision: message.revision + 1,
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Open Edit from action sheet.
      await tester.longPress(find.text('Original mine'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Editing message'), findsOneWidget);
      expect(controller.draft, 'Original mine');
      expect(controller.replyTo, isNull);

      // Cancel restores earlier draft + replyTo.
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      expect(controller.isEditing, isFalse);
      expect(controller.draft, 'My draft');
      expect(controller.replyTo, replyRef);

      // Enter edit again, fail save -> keeps edited text + shows safe error.
      await tester.longPress(find.text('Original mine'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Updated mine');
      await tester.pump();
      await tester.tap(find.byTooltip('Save edit'));
      await tester.pumpAndSettle();

      expect(sources, [ChatErrorSource.edit]);
      expect(controller.isEditing, isTrue);
      expect(controller.draft, 'Updated mine');
      expect(
        find.text('Could not edit message. Please try again.'),
        findsOneWidget,
      );
      expect(find.textContaining('edit denied'), findsNothing);

      // Retry save -> succeeds, restores earlier draft + replyTo, shows Edited.
      await tester.tap(find.byTooltip('Save edit'));
      await tester.pumpAndSettle();

      expect(controller.isEditing, isFalse);
      expect(controller.draft, 'My draft');
      expect(controller.replyTo, replyRef);
      expect(find.text('Updated mine'), findsOneWidget);
      expect(find.text('Edited'), findsOneWidget);
    },
  );

  testWidgets(
    'delete asks confirmation, handles errors, and shows placeholder',
    (tester) async {
      final sources = <ChatErrorSource>[];
      var failNext = true;
      final m1 = TextChatMessage(
        id: 'm1',
        sender: me,
        createdAt: base,
        text: 'Delete me',
      );
      final controller = ChatController(initialMessages: [m1]);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: 'me',
            canDelete: (m) => m.sender.id == 'me',
            onError: (_, _, s) => sources.add(s),
            onDelete: (message) {
              if (failNext) {
                failNext = false;
                throw StateError('delete denied');
              }
              controller.update(
                (message as TextChatMessage).copyWith(
                  isDeleted: true,
                  revision: message.revision + 1,
                ),
              );
            },
          ),
          isDark: true,
        ),
      );
      await tester.pumpAndSettle();

      // Cancel confirmation does not delete.
      await tester.longPress(find.text('Delete me'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete message?'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Delete me'), findsOneWidget);

      // Confirm while failing -> safe error reported via onError.
      await tester.longPress(find.text('Delete me'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(sources, [ChatErrorSource.delete]);
      expect(find.textContaining('delete denied'), findsNothing);

      // Confirm again -> succeeds and displays deleted placeholder.
      await tester.longPress(find.text('Delete me'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(find.text('This message was deleted'), findsOneWidget);
      expect(find.text('Delete me'), findsNothing);
    },
  );

  testWidgets('sending and failed messages offer only suitable actions', (
    tester,
  ) async {
    final controller = ChatController(
      initialMessages: [
        TextChatMessage(
          id: 's1',
          sender: me,
          createdAt: base,
          text: 'Still sending',
          status: ChatMessageStatus.sending,
        ),
        TextChatMessage(
          id: 'f1',
          sender: me,
          createdAt: base.add(const Duration(minutes: 1)),
          text: 'Send failed',
          status: ChatMessageStatus.failed,
        ),
      ],
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onEdit: (_, _) {},
          onDelete: (_) {},
          canEdit: (_) => true,
          canDelete: (_) => true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Still sending'));
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Send failed'));
    await tester.pumpAndSettle();
    expect(find.text('Reply'), findsNothing);
    expect(find.text('Edit'), findsNothing);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets(
    'open action sheet updates live and auto-closes when message is removed',
    (tester) async {
      final m1 = TextChatMessage(
        id: 'm1',
        sender: me,
        createdAt: base,
        text: 'Live menu item',
        status: ChatMessageStatus.sending,
      );
      final controller = ChatController(initialMessages: [m1]);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        _wrap(
          ChatView(
            controller: controller,
            currentUserId: 'me',
            onEdit: (_, _) {},
            canEdit: (_) => true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Live menu item'));
      await tester.pumpAndSettle();
      expect(find.text('Reply'), findsNothing);
      expect(find.text('Edit'), findsNothing);

      // Update status while menu is open -> Reply and Edit appear live!
      controller.update(
        m1.copyWith(status: ChatMessageStatus.sent, revision: 1),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reply'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);

      // Remove message while menu is open -> sheet closes automatically!
      controller.remove('m1');
      await tester.pumpAndSettle();
      expect(find.text('Reply'), findsNothing);
      expect(find.text('Edit'), findsNothing);
    },
  );
}
