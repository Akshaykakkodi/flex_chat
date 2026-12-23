import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../config/chat_builders.dart';
import '../config/chat_strings.dart';
import '../config/date_grouping.dart';
import '../controller/chat_controller.dart';
import '../models/chat_failure.dart';
import '../models/chat_message.dart';
import '../models/chat_state.dart';
import 'jump_to_latest_button.dart';
import 'load_older_header.dart';
import 'message_row.dart';
import 'unread_divider.dart';

/// Anchored dual-sliver lazy message list.
///
/// Uses a reversed [CustomScrollView] with a `center` anchor so:
/// - Loading older messages appends beyond the viewport and never moves the
///   user's reading position.
/// - New incoming messages follow automatically only when already at the
///   bottom (or when [scrollToBottomSignal] fires on user send). When the user
///   is reading older history, new messages grow on the opposite side of the
///   center key without shifting a single pixel.
/// - Structural layout only rebuilds on `controller.listVersion`; status/text
///   updates rebuild only the single affected [MessageRow].
class MessageList extends StatefulWidget {
  /// Creates an anchored lazy message list bound to [controller].
  const MessageList({
    super.key,
    required this.controller,
    required this.currentUserId,
    required this.strings,
    required this.groupingWindow,
    required this.loadOlderThreshold,
    this.scrollToBottomSignal,
    this.onLoadOlder,
    this.unreadDividerBuilder,
    this.messageBuilders = const <Type, ChatMessageContentBuilder>{},
    this.unknownMessageBuilder,
    this.avatarBuilder,
    this.bubbleBuilder,
    this.dateSeparatorBuilder,
    this.dateFormatter,
    this.timeFormatter,
    this.onRetry,
    this.onError,
  });

  /// Controller providing messages, pagination state, and rebuild signals.
  final ChatController controller;

  /// Current authenticated user's ID.
  final String currentUserId;

  /// Localized string table.
  final ChatStrings strings;

  /// Maximum duration between adjacent messages in the same visual group.
  final Duration groupingWindow;

  /// Distance in pixels from the oldest edge that triggers [onLoadOlder].
  final double loadOlderThreshold;

  /// Optional trigger incremented when the user sends a message so the view
  /// jumps/scrolls to the newest message.
  final ValueListenable<int>? scrollToBottomSignal;

  /// Optional callback invoked when more older history should be fetched.
  final FutureOr<void> Function()? onLoadOlder;

  /// Optional custom builder replacing [UnreadDivider].
  final WidgetBuilder? unreadDividerBuilder;

  /// Type-keyed custom message builders.
  final Map<Type, ChatMessageContentBuilder> messageBuilders;

  /// Fallback builder for unregistered message types.
  final ChatMessageContentBuilder? unknownMessageBuilder;

  /// Optional avatar builder override.
  final ChatAvatarBuilder? avatarBuilder;

  /// Optional bubble chrome builder override.
  final ChatBubbleBuilder? bubbleBuilder;

  /// Optional date separator builder override.
  final ChatDateSeparatorBuilder? dateSeparatorBuilder;

  /// Optional date label formatter.
  final ChatDateFormatter? dateFormatter;

  /// Optional timestamp formatter.
  final ChatTimeFormatter? timeFormatter;

  /// Optional retry handler for failed messages.
  final ValueChanged<ChatMessage>? onRetry;

  /// Optional error callback for pagination or custom builder errors.
  final ChatErrorCallback? onError;

  @override
  State<MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<MessageList> {
  static const double _anchorThreshold = 48.0;
  static const double _jumpButtonThreshold = 120.0;
  static const double _bottomEpsilon = 8.0;

  final ScrollController _scrollController = ScrollController();
  final Key _centerKey = const ValueKey<String>('flex_chat_center_sliver');

  String? _anchorMessageId;
  bool _showJumpToLatest = false;
  int _newMessageCount = 0;
  bool _isLoadOlderInFlight = false;
  bool _scrollToBottomPending = false;
  late bool _lastIsLoadingOlder;
  late ChatFailure? _lastLoadOlderError;
  late String? _lastUnreadId;

  @override
  void initState() {
    super.initState();
    _syncPaginationSnapshot();
    _scrollController.addListener(_handleScroll);
    widget.controller.listVersion.addListener(_handleListVersionChanged);
    widget.controller.addListener(_handleControllerChanged);
    widget.scrollToBottomSignal?.addListener(_handleScrollToBottomSignal);
    _schedulePaginationCheck();
  }

  void _syncPaginationSnapshot() {
    _lastIsLoadingOlder = widget.controller.isLoadingOlder;
    _lastLoadOlderError = widget.controller.loadOlderError;
    _lastUnreadId = widget.controller.firstUnreadMessageId;
  }

  void _schedulePaginationCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _maybeTriggerLoadOlder(_scrollController.position);
    });
  }

  @override
  void didUpdateWidget(covariant MessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.listVersion.removeListener(
        _handleListVersionChanged,
      );
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.listVersion.addListener(_handleListVersionChanged);
      widget.controller.addListener(_handleControllerChanged);
      _anchorMessageId = null;
      _newMessageCount = 0;
      _showJumpToLatest = false;
    }
    if (oldWidget.scrollToBottomSignal != widget.scrollToBottomSignal) {
      oldWidget.scrollToBottomSignal?.removeListener(
        _handleScrollToBottomSignal,
      );
      widget.scrollToBottomSignal?.addListener(_handleScrollToBottomSignal);
    }
  }

  @override
  void dispose() {
    widget.scrollToBottomSignal?.removeListener(_handleScrollToBottomSignal);
    widget.controller.listVersion.removeListener(_handleListVersionChanged);
    widget.controller.removeListener(_handleControllerChanged);
    _scrollController
      ..removeListener(_handleScroll)
      ..dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) return;
    final c = widget.controller;
    if (c.isLoadingOlder == _lastIsLoadingOlder &&
        c.loadOlderError == _lastLoadOlderError &&
        c.firstUnreadMessageId == _lastUnreadId) {
      return;
    }
    setState(_syncPaginationSnapshot);
  }

  void _handleListVersionChanged() {
    if (!mounted) return;
    final messages = widget.controller.messages;
    if (_anchorMessageId != null) {
      final anchorIndex = _indexOfId(messages, _anchorMessageId!);
      if (anchorIndex == -1) {
        _anchorMessageId = null;
        _newMessageCount = 0;
      } else {
        _newMessageCount = messages.length - 1 - anchorIndex;
      }
    }
    setState(() {});
  }

  void _handleScrollToBottomSignal() {
    _jumpToLatest(animate: true);
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final distanceFromBottom = position.pixels - position.minScrollExtent;

    var needsRebuild = false;

    if (distanceFromBottom <= _bottomEpsilon) {
      if (_anchorMessageId != null || _newMessageCount != 0) {
        _anchorMessageId = null;
        _newMessageCount = 0;
        needsRebuild = true;
      }
    } else if (distanceFromBottom > _anchorThreshold &&
        _anchorMessageId == null) {
      final messages = widget.controller.messages;
      if (messages.isNotEmpty) {
        _anchorMessageId = messages.last.id;
        _newMessageCount = 0;
        needsRebuild = true;
      }
    }

    final shouldShowJump =
        distanceFromBottom > _jumpButtonThreshold || _newMessageCount > 0;
    if (shouldShowJump != _showJumpToLatest) {
      _showJumpToLatest = shouldShowJump;
      needsRebuild = true;
    }

    if (needsRebuild && mounted) {
      setState(() {});
    }

    _maybeTriggerLoadOlder(position);
  }

  void _maybeTriggerLoadOlder(ScrollPosition position) {
    if (position.maxScrollExtent - position.pixels >
        widget.loadOlderThreshold) {
      return;
    }
    unawaited(_triggerLoadOlder());
  }

  Future<void> _triggerLoadOlder({bool force = false}) async {
    final onLoadOlder = widget.onLoadOlder;
    if (onLoadOlder == null) return;
    if (_isLoadOlderInFlight || widget.controller.isLoadingOlder) return;
    if (!force &&
        (!widget.controller.hasMoreOlder ||
            widget.controller.loadOlderError != null)) {
      return;
    }

    _isLoadOlderInFlight = true;
    widget.controller.setLoadOlderError(null);
    widget.controller.setLoadingOlder(true);

    try {
      await onLoadOlder();
    } catch (error, stackTrace) {
      widget.controller.setLoadOlderError(
        ChatFailure(message: widget.strings.loadOlderError),
      );
      widget.onError?.call(error, stackTrace, ChatErrorSource.loadOlder);
    } finally {
      _isLoadOlderInFlight = false;
      widget.controller.setLoadingOlder(false);
    }
  }

  void _jumpToLatest({required bool animate}) {
    final hadAnchor = _anchorMessageId != null || _newMessageCount != 0;
    if (hadAnchor || _showJumpToLatest) {
      setState(() {
        _anchorMessageId = null;
        _newMessageCount = 0;
        _showJumpToLatest = false;
      });
    }

    if (_scrollToBottomPending) return;
    _scrollToBottomPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToBottomPending = false;
      if (!mounted || !_scrollController.hasClients) return;
      final disableAnimations = MediaQuery.disableAnimationsOf(context);
      if (!animate || disableAnimations) {
        _scrollController.jumpTo(0.0);
      } else {
        unawaited(
          _scrollController.animateTo(
            0.0,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    });
  }

  int _indexOfId(List<ChatMessage> messages, String id) {
    for (var i = messages.length - 1; i >= 0; i--) {
      if (messages[i].id == id) return i;
    }
    return -1;
  }

  Widget _buildRowForIndex(List<ChatMessage> messages, int index) {
    final current = messages[index];
    final previous = index > 0 ? messages[index - 1] : null;
    final next = index < messages.length - 1 ? messages[index + 1] : null;
    final unreadId = widget.controller.firstUnreadMessageId;
    final showUnread = unreadId != null && unreadId == current.id;

    final groupPosition = computeMessageGroupPosition(
      previous: previous,
      current: current,
      next: next,
      groupingWindow: widget.groupingWindow,
      unreadBoundaryBeforeCurrent: showUnread,
      unreadBoundaryAfterCurrent: next != null && unreadId == next.id,
    );

    return MessageRow(
      key: ValueKey<String>(current.id),
      controller: widget.controller,
      messageId: current.id,
      currentUserId: widget.currentUserId,
      groupPosition: groupPosition,
      strings: widget.strings,
      showUnreadDivider: showUnread,
      unreadDividerBuilder:
          widget.unreadDividerBuilder ??
          (_) => UnreadDivider(strings: widget.strings),
      messageBuilders: widget.messageBuilders,
      unknownMessageBuilder: widget.unknownMessageBuilder,
      avatarBuilder: widget.avatarBuilder,
      bubbleBuilder: widget.bubbleBuilder,
      dateSeparatorBuilder: widget.dateSeparatorBuilder,
      dateFormatter: widget.dateFormatter,
      timeFormatter: widget.timeFormatter,
      onRetry: widget.onRetry,
      onError: widget.onError,
    );
  }

  @override
  Widget build(BuildContext context) {
    final messages = widget.controller.messages;
    final anchorIndex = _anchorMessageId == null
        ? messages.length - 1
        : _indexOfId(messages, _anchorMessageId!);
    final effectiveAnchor = anchorIndex == -1
        ? messages.length - 1
        : anchorIndex;

    final olderCount = effectiveAnchor + 1;
    final newerCount = messages.length - olderCount;
    final showPaginationSlot =
        widget.controller.isLoadingOlder ||
        widget.controller.loadOlderError != null;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final jumpVisible = _showJumpToLatest || _newMessageCount > 0;

    return Stack(
      children: <Widget>[
        CustomScrollView(
          controller: _scrollController,
          reverse: true,
          center: _centerKey,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: <Widget>[
            // Constant bottom breathing room placed before newerSliver so it
            // stays below the newest message without ever shifting the anchor.
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            if (newerCount > 0)
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, newerIndex) {
                    final messageIndex = effectiveAnchor + 1 + newerIndex;
                    return _buildRowForIndex(messages, messageIndex);
                  },
                  childCount: newerCount,
                  findChildIndexCallback: (key) {
                    if (key is! ValueKey<String>) return null;
                    final idx = _indexOfId(messages, key.value);
                    if (idx <= effectiveAnchor) return null;
                    return idx - (effectiveAnchor + 1);
                  },
                ),
              ),
            SliverPadding(
              key: _centerKey,
              padding: const EdgeInsets.only(top: 12),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, olderIndex) {
                    if (olderIndex == olderCount) {
                      return LoadOlderHeader(
                        key: const ValueKey<String>('flex_chat_load_older'),
                        isLoading: widget.controller.isLoadingOlder,
                        error: widget.controller.loadOlderError,
                        strings: widget.strings,
                        onRetry: widget.onLoadOlder == null
                            ? null
                            : () => unawaited(_triggerLoadOlder(force: true)),
                      );
                    }
                    final messageIndex = effectiveAnchor - olderIndex;
                    return _buildRowForIndex(messages, messageIndex);
                  },
                  childCount: olderCount + (showPaginationSlot ? 1 : 0),
                  findChildIndexCallback: (key) {
                    if (key is! ValueKey<String>) return null;
                    if (key.value == 'flex_chat_load_older') {
                      return showPaginationSlot ? olderCount : null;
                    }
                    final idx = _indexOfId(messages, key.value);
                    if (idx == -1 || idx > effectiveAnchor) return null;
                    return effectiveAnchor - idx;
                  },
                ),
              ),
            ),
          ],
        ),
        PositionedDirectional(
          end: 16,
          bottom: 16,
          child: disableAnimations
              ? (jumpVisible
                    ? JumpToLatestButton(
                        strings: widget.strings,
                        unreadCount: _newMessageCount,
                        onPressed: () => _jumpToLatest(animate: false),
                      )
                    : const SizedBox.shrink())
              : AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: jumpVisible
                      ? JumpToLatestButton(
                          key: const ValueKey<String>('jump_visible'),
                          strings: widget.strings,
                          unreadCount: _newMessageCount,
                          onPressed: () => _jumpToLatest(animate: true),
                        )
                      : const SizedBox.shrink(
                          key: ValueKey<String>('jump_hidden'),
                        ),
                ),
        ),
      ],
    );
  }
}
