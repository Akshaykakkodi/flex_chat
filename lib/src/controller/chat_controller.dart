import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/chat_failure.dart';
import '../models/chat_message.dart';
import '../models/chat_reply_reference.dart';
import '../models/chat_state.dart';
import 'message_order.dart';

/// Holds chat messages, pagination flags, loading/offline state, unread anchor,
/// and composer draft for a `ChatView`.
///
/// **Ownership & disposal:** The **host app** creates, owns, and disposes
/// [ChatController]. `ChatView` never disposes a controller passed to it.
/// Every mutator and state update is a safe no-op after [dispose] is called.
///
/// **Performance:** Structural changes (insert, remove, prepend, replaceAll, or
/// updates that change message ordering or sender) increment [listVersion].
/// In-place content or status updates only fire the affected message's
/// [listenableFor] notifier (and [ChangeNotifier] listeners) so `ChatView`
/// rebuilds only the changed row.
class ChatController extends ChangeNotifier {
  /// Creates a controller with optional initial messages and view state.
  ChatController({
    Iterable<ChatMessage> initialMessages = const <ChatMessage>[],
    this._loadState = ChatLoadState.ready,
    this._hasMoreOlder = false,
    this._isOffline = false,
    this._error,
    this._firstUnreadMessageId,
    String initialDraft = '',
    ChatReplyReference? initialReplyTo,
  }) : _draft = initialDraft,
       _replyTo = initialReplyTo {
    if (initialMessages.isNotEmpty) {
      _messages.addAll(_dedupeAndSort(initialMessages));
      _rebuildIndex();
    }
    _unmodifiableMessages = UnmodifiableListView<ChatMessage>(_messages);
  }

  final List<ChatMessage> _messages = <ChatMessage>[];
  late final UnmodifiableListView<ChatMessage> _unmodifiableMessages;
  final Map<String, int> _indexById = <String, int>{};
  final Map<String, ValueNotifier<ChatMessage>> _itemNotifiers =
      <String, ValueNotifier<ChatMessage>>{};
  final ValueNotifier<int> _listVersion = ValueNotifier<int>(0);

  ChatLoadState _loadState;
  bool _isLoadingOlder = false;
  bool _hasMoreOlder;
  bool _isOffline;
  ChatFailure? _error;
  ChatFailure? _loadOlderError;
  String? _firstUnreadMessageId;
  String _draft;
  ChatReplyReference? _replyTo;
  ChatMessage? _editingMessage;
  String _savedDraftBeforeEdit = '';
  ChatReplyReference? _savedReplyBeforeEdit;
  bool _disposed = false;

  /// Read-only list of messages ordered oldest to newest.
  UnmodifiableListView<ChatMessage> get messages => _unmodifiableMessages;

  /// Number of messages currently held by the controller.
  int get length => _messages.length;

  /// Whether [dispose] has already been called.
  bool get isDisposed => _disposed;

  /// Monotonically increasing counter bumped whenever list structure, order,
  /// or sender identity changes (used by the list view to avoid full rebuilds
  /// on status-only message updates).
  ValueListenable<int> get listVersion => _listVersion;

  /// Current screen-level loading state.
  ChatLoadState get loadState => _loadState;

  /// Whether an older-page fetch is currently in flight.
  bool get isLoadingOlder => _isLoadingOlder;

  /// Whether the host has indicated more older messages can be paginated.
  bool get hasMoreOlder => _hasMoreOlder;

  /// Whether the chat should display an offline indicator banner.
  bool get isOffline => _isOffline;

  /// Safe user-facing error shown when [loadState] is [ChatLoadState.error].
  ChatFailure? get error => _error;

  /// Safe user-facing error shown inline when loading older messages failed.
  ChatFailure? get loadOlderError => _loadOlderError;

  /// ID of the first unread message where the unread divider is anchored, or
  /// `null` when no divider should be shown.
  String? get firstUnreadMessageId => _firstUnreadMessageId;

  /// Current composer draft text retained across rebuilds and resizes.
  String get draft => _draft;

  /// Active reply target retained alongside [draft], or `null` when not
  /// replying.
  ChatReplyReference? get replyTo => _replyTo;

  /// Message currently being edited in the composer, or `null` when composing
  /// a new message.
  ChatMessage? get editingMessage => _editingMessage;

  /// Whether the composer is currently editing an existing message.
  bool get isEditing => _editingMessage != null;

  /// Looks up a message by its stable unique [id] in O(1) time.
  ChatMessage? byId(String id) {
    final index = _indexById[id];
    if (index == null) return null;
    return _messages[index];
  }

  /// Returns a per-message [ValueListenable] for rebuilding only the row with
  /// [id] when that message updates.
  ///
  /// Returns `null` if the controller is disposed or [id] is not present.
  ValueListenable<ChatMessage>? listenableFor(String id) {
    if (_disposed) return null;
    final message = byId(id);
    if (message == null) return null;
    return _itemNotifiers.putIfAbsent(
      id,
      () => ValueNotifier<ChatMessage>(message),
    );
  }

  /// Inserts [message] in chronological order.
  ///
  /// If a message with the same [ChatMessage.id] already exists, delegates to
  /// [update] instead of creating a duplicate. Returns `true` if the message
  /// was inserted or replaced, or `false` if ignored (stale or disposed).
  bool insert(ChatMessage message) {
    if (_disposed) return false;
    if (_indexById.containsKey(message.id)) {
      return update(message);
    }

    final insertIndex = _findInsertionIndex(message);
    _messages.insert(insertIndex, message);
    _updateIndicesFrom(insertIndex);

    _bumpListVersion();
    notifyListeners();
    return true;
  }

  /// Replaces an existing message matched by [ChatMessage.id].
  ///
  /// Out-of-order or identical updates are safely ignored (returns `false`).
  /// Returns `false` if no message with that ID exists or if the controller is
  /// disposed.
  bool update(ChatMessage message) {
    if (_disposed) return false;
    final existingIndex = _indexById[message.id];
    if (existingIndex == null) return false;

    final existing = _messages[existingIndex];
    if (!shouldApplyMessageUpdate(existing, message)) {
      return false;
    }

    final orderOrGroupingChanged =
        existing.createdAt != message.createdAt ||
        existing.sender.id != message.sender.id ||
        existing.isGroupable != message.isGroupable;

    if (orderOrGroupingChanged) {
      _messages.removeAt(existingIndex);
      final newIndex = _findInsertionIndex(message);
      _messages.insert(newIndex, message);
      final start = existingIndex < newIndex ? existingIndex : newIndex;
      _updateIndicesFrom(start);
      _notifyItem(message);
      _bumpListVersion();
    } else {
      _messages[existingIndex] = message;
      _notifyItem(message);
    }

    if (_editingMessage?.id == message.id) {
      if (message.isDeleted) {
        _restoreDraftAfterEdit();
      } else {
        _editingMessage = message;
      }
    }

    notifyListeners();
    return true;
  }

  /// Removes the message with [id].
  ///
  /// Returns `true` if removed, or `false` if absent or disposed.
  bool remove(String id) {
    if (_disposed) return false;
    final index = _indexById.remove(id);
    if (index == null) return false;

    _messages.removeAt(index);
    _updateIndicesFrom(index);
    _disposeItemNotifier(id);

    if (_firstUnreadMessageId == id) {
      _firstUnreadMessageId = null;
    }
    if (_editingMessage?.id == id) {
      _restoreDraftAfterEdit();
    }

    _bumpListVersion();
    notifyListeners();
    return true;
  }

  /// Atomically prepends a batch of [olderMessages] while deduplicating by ID.
  ///
  /// Existing messages with matching IDs are updated if the incoming copy is
  /// fresher (without creating duplicates). Returns the number of newly added
  /// messages.
  int prepend(Iterable<ChatMessage> olderMessages, {bool? hasMoreOlder}) {
    if (_disposed) return 0;

    final dedupedBatch = _dedupeAndSort(olderMessages);
    final newMessages = <ChatMessage>[];
    final updatedItems = <ChatMessage>[];
    var orderChanged = false;

    for (final candidate in dedupedBatch) {
      final existingIndex = _indexById[candidate.id];
      if (existingIndex == null) {
        newMessages.add(candidate);
        continue;
      }

      final existing = _messages[existingIndex];
      if (shouldApplyMessageUpdate(existing, candidate)) {
        if (existing.createdAt != candidate.createdAt ||
            existing.sender.id != candidate.sender.id ||
            existing.isGroupable != candidate.isGroupable) {
          orderChanged = true;
        }
        _messages[existingIndex] = candidate;
        updatedItems.add(candidate);
      }
    }

    final hasMoreChanged =
        hasMoreOlder != null && hasMoreOlder != _hasMoreOlder;
    if (hasMoreChanged) {
      _hasMoreOlder = hasMoreOlder;
    }

    if (newMessages.isEmpty && updatedItems.isEmpty && !hasMoreChanged) {
      return 0;
    }

    if (newMessages.isNotEmpty) {
      final combined = _mergeSorted(newMessages, _messages);
      _messages
        ..clear()
        ..addAll(combined);
      _rebuildIndex();
    } else if (orderChanged) {
      _messages.sort(compareChatMessages);
      _rebuildIndex();
    }

    for (final item in updatedItems) {
      _notifyItem(item);
    }

    if (newMessages.isNotEmpty || orderChanged) {
      _bumpListVersion();
    }

    notifyListeners();
    return newMessages.length;
  }

  /// Replaces the entire message list atomically.
  ///
  /// Deduplicates by ID and sorts chronologically oldest to newest.
  void replaceAll(
    Iterable<ChatMessage> messages, {
    bool? hasMoreOlder,
    String? firstUnreadMessageId,
    bool updateFirstUnread = false,
  }) {
    if (_disposed) return;

    final nextMessages = _dedupeAndSort(messages);
    final nextIds = <String>{for (final m in nextMessages) m.id};

    // Dispose notifiers for removed IDs.
    final staleIds = _itemNotifiers.keys
        .where((id) => !nextIds.contains(id))
        .toList(growable: false);
    for (final id in staleIds) {
      _disposeItemNotifier(id);
    }

    _messages
      ..clear()
      ..addAll(nextMessages);
    _rebuildIndex();

    for (final message in _messages) {
      _notifyItem(message);
    }

    if (hasMoreOlder != null) {
      _hasMoreOlder = hasMoreOlder;
    }
    if (updateFirstUnread) {
      _firstUnreadMessageId = firstUnreadMessageId;
    } else if (_firstUnreadMessageId != null &&
        !nextIds.contains(_firstUnreadMessageId)) {
      _firstUnreadMessageId = null;
    }

    final editingId = _editingMessage?.id;
    if (editingId != null) {
      final refreshed = byId(editingId);
      if (refreshed == null || refreshed.isDeleted) {
        _restoreDraftAfterEdit();
      } else {
        _editingMessage = refreshed;
      }
    }

    _bumpListVersion();
    notifyListeners();
  }

  /// Updates the screen-level [state] and optional safe [error].
  ///
  /// When [state] is not [ChatLoadState.error], [error] is cleared unless
  /// explicitly supplied.
  void setLoadState(ChatLoadState state, {ChatFailure? error}) {
    if (_disposed) return;
    final nextError = state == ChatLoadState.error ? error : null;
    if (_loadState == state && _error == nextError) return;
    _loadState = state;
    _error = nextError;
    notifyListeners();
  }

  /// Sets whether an older-page fetch is currently running.
  void setLoadingOlder(bool value) {
    if (_disposed || _isLoadingOlder == value) return;
    _isLoadingOlder = value;
    notifyListeners();
  }

  /// Sets whether additional older pages are available.
  void setHasMoreOlder(bool value) {
    if (_disposed || _hasMoreOlder == value) return;
    _hasMoreOlder = value;
    notifyListeners();
  }

  /// Sets or clears the safe inline error displayed when loading older history
  /// fails. Does not clear existing messages.
  void setLoadOlderError(ChatFailure? failure) {
    if (_disposed || _loadOlderError == failure) return;
    _loadOlderError = failure;
    notifyListeners();
  }

  /// Toggles the offline indicator banner.
  void setOffline(bool value) {
    if (_disposed || _isOffline == value) return;
    _isOffline = value;
    notifyListeners();
  }

  /// Anchors the unread divider before [messageId], or clears it with `null`.
  void setFirstUnreadMessageId(String? messageId) {
    if (_disposed || _firstUnreadMessageId == messageId) return;
    _firstUnreadMessageId = messageId;
    _bumpListVersion();
    notifyListeners();
  }

  /// Removes the unread divider anchor.
  void clearUnreadDivider() => setFirstUnreadMessageId(null);

  /// Updates the retained composer [text] draft.
  void setDraft(String text) {
    if (_disposed || _draft == text) return;
    _draft = text;
    notifyListeners();
  }

  /// Clears the retained composer draft.
  void clearDraft() => setDraft('');

  /// Sets the active reply target retained alongside [draft].
  ///
  /// Ignored while editing an existing message (call [cancelEditing] first).
  void setReplyTo(ChatReplyReference? reply) {
    if (_disposed || _editingMessage != null || _replyTo == reply) return;
    _replyTo = reply;
    notifyListeners();
  }

  /// Clears the active reply target.
  void clearReplyTo() {
    if (_disposed || _replyTo == null) return;
    _replyTo = null;
    notifyListeners();
  }

  /// Enters edit mode for [message], saving the current [draft] and [replyTo]
  /// so they are restored when editing is cancelled or completed.
  ///
  /// Ignored for deleted messages, system messages, or after [dispose].
  void startEditing(ChatMessage message) {
    if (_disposed || message.isDeleted || message is SystemChatMessage) return;
    if (_editingMessage == null) {
      _savedDraftBeforeEdit = _draft;
      _savedReplyBeforeEdit = _replyTo;
    }
    _editingMessage = message;
    _replyTo = null;
    _draft = message.semanticText ?? '';
    notifyListeners();
  }

  /// Exits edit mode and restores the draft and reply target that were active
  /// before [startEditing] was called.
  void cancelEditing() {
    if (_disposed || _editingMessage == null) return;
    _restoreDraftAfterEdit();
    notifyListeners();
  }

  /// Completes edit mode after a successful host edit callback, restoring the
  /// earlier draft and reply target.
  void finishEditing() => cancelEditing();

  void _restoreDraftAfterEdit() {
    _editingMessage = null;
    _draft = _savedDraftBeforeEdit;
    _replyTo = _savedReplyBeforeEdit;
    _savedDraftBeforeEdit = '';
    _savedReplyBeforeEdit = null;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final notifier in _itemNotifiers.values) {
      notifier.dispose();
    }
    _itemNotifiers.clear();
    _listVersion.dispose();
    super.dispose();
  }

  int _findInsertionIndex(ChatMessage message) {
    // Fast path for the common case: appending a newer message.
    if (_messages.isEmpty ||
        compareChatMessages(_messages.last, message) <= 0) {
      return _messages.length;
    }

    var low = 0;
    var high = _messages.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (compareChatMessages(_messages[mid], message) <= 0) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  void _rebuildIndex() {
    _indexById.clear();
    for (var i = 0; i < _messages.length; i++) {
      _indexById[_messages[i].id] = i;
    }
  }

  void _updateIndicesFrom(int startIndex) {
    for (var i = startIndex; i < _messages.length; i++) {
      _indexById[_messages[i].id] = i;
    }
  }

  void _notifyItem(ChatMessage message) {
    final notifier = _itemNotifiers[message.id];
    if (notifier != null) {
      notifier.value = message;
    }
  }

  void _disposeItemNotifier(String id) {
    _itemNotifiers.remove(id)?.dispose();
  }

  void _bumpListVersion() {
    _listVersion.value = _listVersion.value + 1;
  }

  static List<ChatMessage> _dedupeAndSort(Iterable<ChatMessage> input) {
    final byId = <String, ChatMessage>{};
    for (final message in input) {
      final existing = byId[message.id];
      if (existing == null || shouldApplyMessageUpdate(existing, message)) {
        byId[message.id] = message;
      }
    }
    final list = byId.values.toList(growable: false);
    list.sort(compareChatMessages);
    return list;
  }

  static List<ChatMessage> _mergeSorted(
    List<ChatMessage> a,
    List<ChatMessage> b,
  ) {
    final merged = List<ChatMessage>.filled(a.length + b.length, a.first);
    var i = 0;
    var j = 0;
    var k = 0;
    while (i < a.length && j < b.length) {
      if (compareChatMessages(a[i], b[j]) <= 0) {
        merged[k++] = a[i++];
      } else {
        merged[k++] = b[j++];
      }
    }
    while (i < a.length) {
      merged[k++] = a[i++];
    }
    while (j < b.length) {
      merged[k++] = b[j++];
    }
    return merged;
  }
}
