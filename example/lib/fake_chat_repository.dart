import 'dart:async';

import 'package:flex_chat/flex_chat.dart';

/// Simulates a backend chat repository with configurable latency, offline mode,
/// deterministic failures, replies, unloaded-message lookup, edits, and deletes.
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
  bool failNextEdit = false;
  bool failNextDelete = false;
  bool failNextRequestMessage = false;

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
    final initial = _generateRange(_oldestLoadedIndex, 22);
    final now = DateTime.now();

    // Seed an edited message, a deleted message, and a reply to an unloaded
    // older message (#42) so every 0.2.0 feature is immediately interactive.
    final editedSample = TextChatMessage(
      id: 'sample-edited',
      sender: currentUser,
      createdAt: now.subtract(const Duration(minutes: 6)),
      text: 'Updated meeting time to 4:00 PM.',
      status: ChatMessageStatus.read,
      isEdited: true,
      editedAt: now.subtract(const Duration(minutes: 5)),
      revision: _revisionCounter++,
    );
    final deletedSample = TextChatMessage(
      id: 'sample-deleted',
      sender: peerUser,
      createdAt: now.subtract(const Duration(minutes: 4)),
      text: 'Removed text',
      isDeleted: true,
      revision: _revisionCounter++,
    );
    final replyToUnloaded = TextChatMessage(
      id: 'sample-reply-unloaded',
      sender: currentUser,
      createdAt: now.subtract(const Duration(minutes: 2)),
      text: 'Sounds good — tap the quote above to fetch message #42!',
      status: ChatMessageStatus.delivered,
      replyTo: const ChatReplyReference(
        messageId: 'hist-42',
        senderName: 'Anila Menon',
        previewText: 'Quick status check for batch #42.',
      ),
      revision: _revisionCounter++,
    );

    controller.replaceAll(
      [...initial, editedSample, deletedSample, replyToUnloaded],
      hasMoreOlder: true,
      firstUnreadMessageId: editedSample.id,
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
      replyTo: draft.replyTo,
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

  Future<void> edit(ChatMessage message, String newText) async {
    await Future<void>.delayed(_latency);
    if (offline || failNextEdit) {
      failNextEdit = false;
      throw StateError('Simulated edit failure');
    }
    if (message is! TextChatMessage) return;
    final now = DateTime.now();
    controller.update(
      message.copyWith(
        text: newText,
        isEdited: true,
        editedAt: now,
        revision: _revisionCounter++,
        updatedAt: now,
      ),
    );
  }

  Future<void> delete(ChatMessage message) async {
    await Future<void>.delayed(_latency);
    if (offline || failNextDelete) {
      failNextDelete = false;
      throw StateError('Simulated delete failure');
    }
    if (message is! TextChatMessage) return;
    controller.update(
      message.copyWith(
        isDeleted: true,
        revision: _revisionCounter++,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<ChatMessage?> requestMessage(String messageId) async {
    await Future<void>.delayed(_latency);
    if (offline || failNextRequestMessage) {
      failNextRequestMessage = false;
      throw StateError('Simulated fetch failure');
    }
    if (messageId.startsWith('hist-')) {
      final index = int.tryParse(messageId.replaceFirst('hist-', ''));
      if (index != null && index >= 0 && index < 200) {
        return _generateRange(index, 1).first;
      }
    }
    return null;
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
