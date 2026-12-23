import 'dart:math' as math;

import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _relativeLuminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  final r = channel(c.r);
  final g = channel(c.g);
  final b = channel(c.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

double _contrastRatio(Color a, Color b) {
  final la = _relativeLuminance(a);
  final lb = _relativeLuminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

void _verifyThemeContrast(ChatTheme theme, String label) {
  expect(
    _contrastRatio(theme.outgoingTextColor, theme.outgoingBubbleColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label outgoing bubble text contrast',
  );
  expect(
    _contrastRatio(theme.incomingTextColor, theme.incomingBubbleColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label incoming bubble text contrast',
  );
  expect(
    _contrastRatio(theme.systemTextColor, theme.systemBubbleColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label system pill text contrast',
  );
  expect(
    _contrastRatio(theme.metaTextColor, theme.backgroundColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label meta text contrast',
  );
  expect(
    _contrastRatio(theme.statusFailedColor, theme.backgroundColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label failed status contrast',
  );
  expect(
    _contrastRatio(theme.statusReadColor, theme.backgroundColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label read status contrast',
  );
  expect(
    _contrastRatio(
      theme.dateSeparatorTextColor,
      theme.dateSeparatorBackgroundColor,
    ),
    greaterThanOrEqualTo(4.5),
    reason: '$label date separator contrast',
  );
  expect(
    _contrastRatio(
      theme.offlineBannerTextColor,
      theme.offlineBannerBackgroundColor,
    ),
    greaterThanOrEqualTo(4.5),
    reason: '$label offline banner contrast',
  );
  expect(
    _contrastRatio(theme.composerTextColor, theme.composerSurfaceColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label composer text contrast',
  );
  expect(
    _contrastRatio(theme.composerHintColor, theme.composerSurfaceColor),
    greaterThanOrEqualTo(4.5),
    reason: '$label composer hint contrast',
  );
  expect(
    _contrastRatio(theme.composerFocusBorderColor, theme.composerSurfaceColor),
    greaterThanOrEqualTo(3.0),
    reason: '$label composer focus indicator contrast',
  );
}

void main() {
  test('light and dark ChatTheme presets meet WCAG AA contrast ratios', () {
    _verifyThemeContrast(ChatTheme.light(), 'light');
    _verifyThemeContrast(ChatTheme.dark(), 'dark');
  });

  testWidgets('exposes screen-reader labels and 48 dp touch targets', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final controller = ChatController(
        isOffline: true,
        firstUnreadMessageId: 'm2',
        loadState: ChatLoadState.ready,
        initialMessages: [
          TextChatMessage(
            id: 'm1',
            sender: const ChatUser(id: 'alice', displayName: 'Alice'),
            createdAt: DateTime(2026, 12, 23, 10, 0),
            text: 'Morning!',
          ),
          TextChatMessage(
            id: 'm2',
            sender: const ChatUser(id: 'me', displayName: 'Me'),
            createdAt: DateTime(2026, 12, 23, 10, 2),
            text: 'Retry me',
            status: ChatMessageStatus.failed,
            failure: const ChatFailure(message: 'Offline'),
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 360,
              height: 640,
              child: ChatView(
                controller: controller,
                currentUserId: 'me',
                onSend: (_) {},
                onRetry: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(RegExp('Alice: Morning!')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Failed')), findsWidgets);
      expect(find.bySemanticsLabel('Retry sending message'), findsOneWidget);
      expect(find.bySemanticsLabel('Send message'), findsOneWidget);
      expect(find.bySemanticsLabel('New messages'), findsOneWidget);

      final sendSize = tester.getSize(find.byTooltip('Send message'));
      expect(sendSize.width, greaterThanOrEqualTo(48));
      expect(sendSize.height, greaterThanOrEqualTo(48));

      final retrySize = tester.getSize(
        find.widgetWithText(TextButton, 'Retry'),
      );
      expect(retrySize.width, greaterThanOrEqualTo(48));
      expect(retrySize.height, greaterThanOrEqualTo(48));
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('respects reduced motion when jumping to latest', (tester) async {
    final now = DateTime(2026, 12, 23, 9, 0);
    final controller = ChatController(
      initialMessages: List<TextChatMessage>.generate(
        35,
        (i) => TextChatMessage(
          id: 'm$i',
          sender: ChatUser(id: i.isEven ? 'alice' : 'me'),
          createdAt: now.add(Duration(minutes: i)),
          text: 'Row $i',
        ),
      ),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(400, 600),
            disableAnimations: true,
          ),
          child: Scaffold(
            body: SizedBox(
              width: 400,
              height: 600,
              child: ChatView(controller: controller, currentUserId: 'me'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, 700));
    await tester.pump();
    // With disableAnimations enabled, no AnimatedSwitcher wraps the button.
    expect(find.byType(AnimatedSwitcher), findsNothing);
    expect(find.byType(JumpToLatestButton), findsOneWidget);

    await tester.tap(find.byType(JumpToLatestButton));
    await tester.pump();
    await tester.pump();
    expect(find.text('Row 34'), findsOneWidget);
  });
}
