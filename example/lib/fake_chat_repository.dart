import 'dart:async';

import 'package:flex_chat/flex_chat.dart';

/// Simulates a backend chat repository with configurable latency, offline mode,
/// and deterministic failures so every `flex_chat` state can be exercised.
class FakeChatRepository {
  FakeChatRepository({
    required this.controller,
    required this.currentUser,
    required this.peerUser,
  });

  final ChatController controller;
  final ChatUser currentUser;
  final ChatUser peerUser;

  bool slowNetwork = false;
  bool offline = false;
  bool failNextSend = false;
  bool failNextPageLoad = false;

  int _oldestLoadedIndex = 0;
  int _nextMessageId = 1000;
  int _revisionCounter = 1;

  Duration get _latency => slowNetwork
      ? const Duration(milliseconds: 1400)
      : const Duration(milliseconds: 220);

  Future<void> loadInitial({bool fail = false}) async {
    controller.setLoadState(ChatLoadState.loading);
    controller.setOffline(offline);
    await Future<void>.delayed(_latency);

    if (fail || offline) {
      controller.setLoadState(
        ChatLoadState.error,
        error: const ChatFailure(
          message: 'Could not reach the demo server. Check your connection.',
        ),
      );
      return;
    }

    _oldestLoadedIndex = 120;
    final initial = _generateRange(_oldestLoadedIndex, 25);
    controller.replaceAll(
      initial,
      hasMoreOlder: true,
      firstUnreadMessageId: initial[initial.length - 3].id,
      updateFirstUnread: true,
    );
    controller.setLoadState(ChatLoadState.ready);
  }

  Future<void> send(ChatDraft draft) async {
    final id = draft.clientId ?? 'local-${_nextMessageId++}';
    final now = DateTime.now();
    final optimistic = TextChatMessage(
      id: id,
      sender: currentUser,
      createdAt: now,
      text: draft.text,
      status: ChatMessageStatus.sending,
      revision: _revisionCounter++,
      updatedAt: now,
    );
    controller.insert(optimistic);

    await Future<void>.delayed(_latency);

    if (offline || failNextSend) {
      failNextSend = false;
      controller.update(
        optimistic.copyWith(
          status: ChatMessageStatus.failed,
          revision: _revisionCounter++,
          updatedAt: DateTime.now(),
          failure: ChatFailure(
            message: offline ? 'No connection' : 'Temporary server error',
          ),
        ),
      );
      return;
    }

    await _progressDelivery(optimistic);
  }

  Future<void> retry(ChatMessage message) async {
    if (message is! TextChatMessage) return;

    final retrying = message.copyWith(
      status: ChatMessageStatus.sending,
      revision: _revisionCounter++,
      updatedAt: DateTime.now(),
      clearFailure: true,
    );
    controller.update(retrying);

    await Future<void>.delayed(_latency);

    if (offline) {
      controller.update(
        retrying.copyWith(
          status: ChatMessageStatus.failed,
          revision: _revisionCounter++,
          updatedAt: DateTime.now(),
          failure: const ChatFailure(message: 'Still offline'),
        ),
      );
      return;
    }

    await _progressDelivery(retrying);
  }

  Future<void> loadOlder() async {
    await Future<void>.delayed(_latency);

    if (offline || failNextPageLoad) {
      failNextPageLoad = false;
      throw StateError('Simulated page load failure');
    }

    if (_oldestLoadedIndex <= 0) {
      controller.setHasMoreOlder(false);
      return;
    }

    final count = _oldestLoadedIndex >= 20 ? 20 : _oldestLoadedIndex;
    _oldestLoadedIndex -= count;
    final batch = _generateRange(_oldestLoadedIndex, count);
    controller.prepend(batch, hasMoreOlder: _oldestLoadedIndex > 0);
  }

  void simulateIncoming({bool malayalam = false}) {
    final now = DateTime.now();
    controller.insert(
      TextChatMessage(
        id: 'peer-${_nextMessageId++}',
        sender: peerUser,
        createdAt: now,
        text: malayalam
            ? 'നമസ്കാരം! പുതിയ അപ്ഡേറ്റ് ഇപ്പോൾ എത്തി. 🚀'
            : 'Incoming message #$_nextMessageId while you browse.',
      ),
    );
  }

  void loadTenThousand() {
    final messages = _generateRange(0, 10000);
    controller.replaceAll(messages, hasMoreOlder: false);
    controller.setLoadState(ChatLoadState.ready);
  }

  void setOffline(bool value) {
    offline = value;
    controller.setOffline(value);
  }

  Future<void> _progressDelivery(TextChatMessage message) async {
    controller.update(
      message.copyWith(
        status: ChatMessageStatus.sent,
        revision: _revisionCounter++,
        updatedAt: DateTime.now(),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));
    controller.update(
      message.copyWith(
        status: ChatMessageStatus.delivered,
        revision: _revisionCounter++,
        updatedAt: DateTime.now(),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 700));
    controller.update(
      message.copyWith(
        status: ChatMessageStatus.read,
        revision: _revisionCounter++,
        updatedAt: DateTime.now(),
      ),
    );
  }

  List<ChatMessage> _generateRange(int start, int count) {
    final anchor = DateTime.now().subtract(Duration(minutes: 10000 - start));
    return List<ChatMessage>.generate(count, (i) {
      final index = start + i;
      final isMine = index % 3 == 0;
      if (index % 25 == 0) {
        return SystemChatMessage(
          id: 'sys-$index',
          sender: peerUser,
          createdAt: anchor.add(Duration(minutes: i)),
          text: 'Section #$index',
        );
      }
      final sampleText = switch (index % 5) {
        0 => 'നമസ്കാരം! ഇത് സന്ദേശം #$index ആണ്. 😊',
        1 => 'Message #$index — testing grouped bubbles and scrolling.',
        2 => 'Quick status check for batch #$index.',
        3 =>
          'Longer note #$index verifying wide-screen line caps and clean wrapping.',
        _ => 'Message #$index',
      };
      return TextChatMessage(
        id: 'hist-$index',
        sender: isMine ? currentUser : peerUser,
        createdAt: anchor.add(Duration(minutes: i)),
        text: sampleText,
        status: isMine ? ChatMessageStatus.read : ChatMessageStatus.sent,
      );
    });
  }
}
