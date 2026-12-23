import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  testWidgets('renders loading, empty, offline banner, and error states', (
    tester,
  ) async {
    final controller = ChatController(
      loadState: ChatLoadState.loading,
      isOffline: true,
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(ChatView(controller: controller, currentUserId: 'me')),
    );

    expect(find.byType(ChatLoadingView), findsOneWidget);
    expect(find.byType(ChatOfflineBanner), findsOneWidget);

    controller.setLoadState(ChatLoadState.ready);
    await tester.pump();
    expect(find.byType(ChatEmptyView), findsOneWidget);
    // Composer remains accessible from empty state.
    expect(find.byType(TextField), findsOneWidget);

    controller.setLoadState(
      ChatLoadState.error,
      error: const ChatFailure(message: 'Unable to reach chat'),
    );
    await tester.pump();
    expect(find.byType(ChatErrorView), findsOneWidget);
    expect(find.text('Unable to reach chat'), findsOneWidget);
  });

  testWidgets('catches throwing onReload and onRetry and reports to onError', (
    tester,
  ) async {
    final sources = <ChatErrorSource>[];
    final controller = ChatController(loadState: ChatLoadState.error);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          onReload: () => throw StateError('reload boom'),
          onRetry: (_) => throw StateError('retry boom'),
          onError: (_, _, source) => sources.add(source),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pump();
    expect(sources, [ChatErrorSource.reload]);
    expect(find.textContaining('reload boom'), findsNothing);

    controller
      ..setLoadState(ChatLoadState.ready)
      ..insert(
        TextChatMessage(
          id: 'm1',
          sender: const ChatUser(id: 'me', displayName: 'Me'),
          createdAt: DateTime(2026, 12, 23, 10, 0),
          text: 'Failed msg',
          status: ChatMessageStatus.failed,
        ),
      );
    await tester.pump();

    await tester.tap(find.widgetWithText(TextButton, 'Retry'));
    await tester.pump();
    expect(sources, [ChatErrorSource.reload, ChatErrorSource.retry]);
    expect(find.textContaining('retry boom'), findsNothing);
  });

  testWidgets('falls back safely when custom state builders throw', (
    tester,
  ) async {
    final sources = <ChatErrorSource>[];
    final controller = ChatController(isOffline: true);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      _wrap(
        ChatView(
          controller: controller,
          currentUserId: 'me',
          offlineBannerBuilder: (_) => throw Exception('offline builder fail'),
          emptyBuilder: (_) => throw Exception('empty builder fail'),
          onError: (_, _, source) => sources.add(source),
        ),
      ),
    );

    expect(find.byType(ChatOfflineBanner), findsOneWidget);
    expect(find.byType(ChatEmptyView), findsOneWidget);
    expect(sources, [ChatErrorSource.builder, ChatErrorSource.builder]);
  });
}
