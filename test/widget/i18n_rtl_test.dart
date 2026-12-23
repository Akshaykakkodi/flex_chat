import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'renders RTL, Malayalam, emoji, and very long unbroken words without overflow',
    (tester) async {
      final now = DateTime(2026, 12, 23, 14, 15);
      final longWord = List<String>.filled(
        4,
        'supercalifragilisticexpialidocious',
      ).join();

      final controller = ChatController(
        initialMessages: [
          TextChatMessage(
            id: 'ml',
            sender: const ChatUser(id: 'alice', displayName: 'അനില'),
            createdAt: now,
            text: 'നമസ്കാരം! എങ്ങനെയുണ്ട്? ഇന്ന് വൈകുന്നേരം കാണാം. 👨‍👩‍👧‍👦🚀✨',
          ),
          TextChatMessage(
            id: 'rtl',
            sender: const ChatUser(id: 'me', displayName: 'Me'),
            createdAt: now.add(const Duration(minutes: 1)),
            text: 'مرحبا بالعالم! كيف حالك اليوم؟ $longWord',
            status: ChatMessageStatus.read,
          ),
        ],
      );
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SizedBox(
                width: 320,
                height: 640,
                child: ChatView(
                  controller: controller,
                  currentUserId: 'me',
                  onSend: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.textContaining('നമസ്കാരം'), findsOneWidget);
      expect(find.textContaining('مرحبا بالعالم'), findsOneWidget);
    },
  );

  testWidgets('applies translatable ChatStrings to UI copy', (tester) async {
    const customStrings = ChatStrings(
      inputHint: 'സന്ദേശം ടൈപ്പ് ചെയ്യുക…',
      statusDelivered: 'എത്തി',
      emptyTitle: 'സന്ദേശങ്ങളൊന്നുമില്ല',
      offlineBanner: 'ഓഫ്‌ലൈൻ ആണ്',
    );

    final controller = ChatController(isOffline: true);
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChatView(
            controller: controller,
            currentUserId: 'me',
            strings: customStrings,
            onSend: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('സന്ദേശം ടൈപ്പ് ചെയ്യുക…'), findsOneWidget);
    expect(find.text('സന്ദേശങ്ങളൊന്നുമില്ല'), findsOneWidget);
    expect(find.text('ഓഫ്‌ലൈൻ ആണ്'), findsOneWidget);

    controller.insert(
      TextChatMessage(
        id: 'm1',
        sender: const ChatUser(id: 'me'),
        createdAt: DateTime(2026, 12, 23, 15, 0),
        text: 'ഹായ്',
        status: ChatMessageStatus.delivered,
      ),
    );
    await tester.pump();
    expect(find.text('എത്തി'), findsOneWidget);
  });
}
