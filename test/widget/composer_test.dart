import 'dart:async';

import 'package:flex_chat/flex_chat.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  testWidgets('ignores whitespace drafts and retains draft across rebuilds', (
    tester,
  ) async {
    final sent = <ChatDraft>[];
    final controller = ChatController(initialDraft: 'Saved draft');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: 'me', onSend: sent.add),
      ),
    );

    expect(find.text('Saved draft'), findsOneWidget);

    // Unmount and remount with the same controller to verify draft retention.
    await tester.pumpWidget(_wrap(const SizedBox.shrink()));
    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: 'me', onSend: sent.add),
      ),
    );
    expect(find.text('Saved draft'), findsOneWidget);

    // Whitespace only cannot be sent.
    await tester.enterText(find.byType(TextField), '   \n  ');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    expect(sent, isEmpty);
  });

  testWidgets('prevents double-send while async onSend is in flight', (
    tester,
  ) async {
    final completer = Completer<void>();
    var calls = 0;
    final controller = ChatController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onSend: (_) {
            calls++;
            return completer.future;
          },
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Hello twice');
    await tester.pump();

    final sendButton = find.byIcon(Icons.send_rounded);
    await tester.tap(sendButton);
    await tester.pump();
    // Attempt duplicate send while submitting.
    final sendBox = find.byType(InkWell);
    await tester.tap(sendBox.last, warnIfMissed: false);
    await tester.pump();

    expect(calls, 1);

    completer.complete();
    await tester.pumpAndSettle();
    expect(controller.draft, isEmpty);
  });

  testWidgets('catches onSend error, keeps draft, and shows safe message', (
    tester,
  ) async {
    ChatErrorSource? source;
    final controller = ChatController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onSend: (_) => throw Exception('secret stack trace details'),
          onError: (_, _, s) => source = s,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'Important message');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();

    expect(source, ChatErrorSource.send);
    expect(controller.draft, 'Important message');
    expect(
      find.text('Could not send message. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('secret stack trace details'), findsNothing);
  });

  testWidgets('send button meets minimum 48 dp touch target', (tester) async {
    final controller = ChatController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: 'me', onSend: (_) {}),
      ),
    );

    final tooltip = find.byTooltip('Send message');
    final size = tester.getSize(tooltip);
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('desktop Enter sends and Shift+Enter keeps newline', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final sent = <ChatDraft>[];
    final controller = ChatController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(controller: controller, currentUserId: 'me', onSend: sent.add),
      ),
    );

    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.enterText(field, 'Line 1');
    await tester.pump();

    // Shift+Enter should NOT send.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
    expect(sent, isEmpty);

    // Plain Enter SHOULD send.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(sent.length, 1);
    expect(sent.first.text, 'Line 1');
    expect(sent.first.clientId, isNotNull);
  });
}
