import 'package:flex_chat/flex_chat.dart';
import 'package:flutter_test/flutter_test.dart';

final class _TestCustomMessage extends ChatMessage {
  const _TestCustomMessage({
    required super.id,
    required super.sender,
    required super.createdAt,
    required this.payload,
  });

  final String payload;

  @override
  bool get isGroupable => false;

  @override
  String get semanticText => payload;
}

void main() {
  final alice = const ChatUser(id: 'u1', displayName: 'Alice Johnson');
  final time = DateTime.utc(2026, 12, 23, 10, 0);

  group('ChatMessageStatus', () {
    test('detects regressions only within the forward delivery chain', () {
      expect(
        ChatMessageStatus.sent.isDeliveryRegressionFrom(
          ChatMessageStatus.delivered,
        ),
        isTrue,
      );
      expect(
        ChatMessageStatus.delivered.isDeliveryRegressionFrom(
          ChatMessageStatus.read,
        ),
        isTrue,
      );
      expect(
        ChatMessageStatus.sending.isDeliveryRegressionFrom(
          ChatMessageStatus.sent,
        ),
        isTrue,
      );
      expect(
        ChatMessageStatus.read.isDeliveryRegressionFrom(ChatMessageStatus.sent),
        isFalse,
      );
      expect(
        ChatMessageStatus.failed.isDeliveryRegressionFrom(
          ChatMessageStatus.sending,
        ),
        isFalse,
      );
      expect(
        ChatMessageStatus.sending.isDeliveryRegressionFrom(
          ChatMessageStatus.failed,
        ),
        isFalse,
      );
    });
  });

  group('ChatUser', () {
    test('computes initials for multi-word, single, emoji, and Malayalam', () {
      expect(alice.initials, 'AJ');
      expect(const ChatUser(id: 'u2', displayName: 'Bob').initials, 'B');
      expect(const ChatUser(id: 'u3').initials, 'U');
      expect(const ChatUser(id: 'u4', displayName: '🙂 User').initials, '🙂U');
      expect(
        const ChatUser(id: 'u5', displayName: 'അനിൽ കുമാർ').initials,
        isNotEmpty,
      );
    });

    test('supports value equality and hashCode', () {
      const a = ChatUser(id: 'u1', displayName: 'Alice');
      const b = ChatUser(id: 'u1', displayName: 'Alice');
      const c = ChatUser(id: 'u1', displayName: 'Alicia');
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a, isNot(equals(c)));
    });
  });

  group('ChatDraft & ChatFailure', () {
    test('ChatDraft.hasContent ignores whitespace-only input', () {
      expect(const ChatDraft(text: '').hasContent, isFalse);
      expect(const ChatDraft(text: '   \n\t ').hasContent, isFalse);
      expect(const ChatDraft(text: ' hi ').hasContent, isTrue);
    });

    test('ChatFailure supports value equality', () {
      const a = ChatFailure(message: 'Network error', code: 'offline');
      const b = ChatFailure(message: 'Network error', code: 'offline');
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });
  });

  group('ChatMessage models', () {
    test('TextChatMessage copyWith updates fields and clears failure', () {
      final failed = TextChatMessage(
        id: 'm1',
        sender: alice,
        createdAt: time,
        text: 'hello',
        status: ChatMessageStatus.failed,
        failure: const ChatFailure(message: 'Send failed'),
      );

      final retried = failed.copyWith(
        status: ChatMessageStatus.sending,
        revision: 1,
        clearFailure: true,
      );

      expect(retried.status, ChatMessageStatus.sending);
      expect(retried.revision, 1);
      expect(retried.failure, isNull);
      expect(retried.text, 'hello');
      expect(retried.semanticText, 'hello');
    });

    test('TextChatMessage equality compares metadata contents', () {
      final a = TextChatMessage(
        id: 'm1',
        sender: alice,
        createdAt: time,
        text: 'hi',
        metadata: const {'k': 'v'},
      );
      final b = TextChatMessage(
        id: 'm1',
        sender: alice,
        createdAt: time,
        text: 'hi',
        metadata: const {'k': 'v'},
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
    });

    test('SystemChatMessage is never groupable', () {
      final system = SystemChatMessage(
        id: 's1',
        sender: alice,
        createdAt: time,
        text: 'Chat created',
      );
      expect(system.isGroupable, isFalse);
      expect(system.semanticText, 'Chat created');
    });

    test('supports custom ChatMessage subclasses without core changes', () {
      final custom = _TestCustomMessage(
        id: 'c1',
        sender: alice,
        createdAt: time,
        payload: 'poll:123',
      );
      final controller = ChatController(initialMessages: [custom]);
      addTearDown(controller.dispose);

      expect(controller.byId('c1'), same(custom));
      expect(custom.isGroupable, isFalse);
      expect(custom.semanticText, 'poll:123');
    });
  });
}
