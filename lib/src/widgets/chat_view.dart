import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/chat_builders.dart';
import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../controller/chat_controller.dart';
import '../models/chat_draft.dart';
import '../models/chat_message.dart';
import '../models/chat_state.dart';
import 'message_composer.dart';
import 'message_list.dart';
import 'state_views.dart';

/// Backend-agnostic chat UI widget displaying immutable messages, delivery
/// states, pagination, loading/empty/offline/error states, and a multiline
/// composer.
///
/// The host app owns networking, storage, authentication, retries, and the
/// lifecycle of [controller] (including calling `controller.dispose()`).
class ChatView extends StatefulWidget {
  /// Creates a [ChatView] connected to [controller].
  const ChatView({
    super.key,
    required this.controller,
    required this.currentUserId,
    this.onSend,
    this.onRetry,
    this.onLoadOlder,
    this.onError,
    this.onReload,
    this.messageBuilders = const <Type, ChatMessageContentBuilder>{},
    this.unknownMessageBuilder,
    this.avatarBuilder,
    this.bubbleBuilder,
    this.dateSeparatorBuilder,
    this.unreadDividerBuilder,
    this.composerBuilder,
    this.emptyBuilder,
    this.loadingBuilder,
    this.errorBuilder,
    this.offlineBannerBuilder,
    this.strings = const ChatStrings(),
    this.theme,
    this.dateFormatter,
    this.timeFormatter,
    this.groupingWindow = const Duration(minutes: 5),
    this.loadOlderThreshold = 200.0,
    this.enabled = true,
  });

  /// Controller holding messages, draft, and view state. Owned and disposed by
  /// the host app.
  final ChatController controller;

  /// ID of the current user, used to align outgoing bubbles and status icons.
  final String currentUserId;

  /// Called when the user submits a non-empty message draft.
  final FutureOr<void> Function(ChatDraft draft)? onSend;

  /// Called when the user taps Retry on a failed message.
  final FutureOr<void> Function(ChatMessage message)? onRetry;

  /// Called when the user scrolls near older history to paginate.
  final FutureOr<void> Function()? onLoadOlder;

  /// Reports exceptions caught from host callbacks or custom builders.
  final ChatErrorCallback? onError;

  /// Called when the user triggers reload from a full-screen error state.
  final FutureOr<void> Function()? onReload;

  /// Type-keyed custom content builders for host-defined `ChatMessage` types.
  final Map<Type, ChatMessageContentBuilder> messageBuilders;

  /// Optional fallback builder for unregistered custom message types.
  final ChatMessageContentBuilder? unknownMessageBuilder;

  /// Optional avatar builder override for users without their own builder.
  final ChatAvatarBuilder? avatarBuilder;

  /// Optional bubble container builder override.
  final ChatBubbleBuilder? bubbleBuilder;

  /// Optional date separator builder override.
  final ChatDateSeparatorBuilder? dateSeparatorBuilder;

  /// Optional unread divider builder override.
  final WidgetBuilder? unreadDividerBuilder;

  /// Optional custom composer replacing the built-in multiline input bar.
  final ChatComposerBuilder? composerBuilder;

  /// Optional empty state builder override.
  final WidgetBuilder? emptyBuilder;

  /// Optional loading state builder override.
  final WidgetBuilder? loadingBuilder;

  /// Optional error state builder override.
  final ChatErrorStateBuilder? errorBuilder;

  /// Optional offline banner builder override.
  final WidgetBuilder? offlineBannerBuilder;

  /// Translatable UI copy and screen-reader labels.
  final ChatStrings strings;

  /// Optional theme override. Defaults to
  /// `Theme.of(context).extension<ChatTheme>()`.
  final ChatTheme? theme;

  /// Optional formatter for calendar date separator labels.
  final ChatDateFormatter? dateFormatter;

  /// Optional formatter for per-message timestamps.
  final ChatTimeFormatter? timeFormatter;

  /// Maximum duration between adjacent messages in the same visual group.
  final Duration groupingWindow;

  /// Distance in pixels from the oldest edge that triggers pagination.
  final double loadOlderThreshold;

  /// Whether the composer allows user input and sending.
  final bool enabled;

  @override
  State<ChatView> createState() => _ChatViewState();
}

class _ChatViewState extends State<ChatView> {
  final ValueNotifier<int> _scrollToBottomSignal = ValueNotifier<int>(0);
  late bool _isOffline;
  late ChatLoadState _loadState;
  late Object? _error;
  late bool _isEmpty;

  @override
  void initState() {
    super.initState();
    _syncShellState();
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant ChatView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      _syncShellState();
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    _scrollToBottomSignal.dispose();
    super.dispose();
  }

  void _syncShellState() {
    _isOffline = widget.controller.isOffline;
    _loadState = widget.controller.loadState;
    _error = widget.controller.error;
    _isEmpty = widget.controller.length == 0;
  }

  void _handleControllerChanged() {
    final c = widget.controller;
    final nextOffline = c.isOffline;
    final nextLoadState = c.loadState;
    final nextError = c.error;
    final nextEmpty = c.length == 0;
    if (nextOffline == _isOffline &&
        nextLoadState == _loadState &&
        nextError == _error &&
        nextEmpty == _isEmpty) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _isOffline = nextOffline;
      _loadState = nextLoadState;
      _error = nextError;
      _isEmpty = nextEmpty;
    });
  }

  Future<void> _handleSend(ChatDraft draft) async {
    final onSend = widget.onSend;
    if (onSend == null) return;
    _scrollToBottomSignal.value = _scrollToBottomSignal.value + 1;
    await onSend(draft);
    _scrollToBottomSignal.value = _scrollToBottomSignal.value + 1;
  }

  Future<void> _handleRetry(ChatMessage message) async {
    final onRetry = widget.onRetry;
    if (onRetry == null) return;
    try {
      await onRetry(message);
    } catch (error, stackTrace) {
      widget.onError?.call(error, stackTrace, ChatErrorSource.retry);
    }
  }

  Future<void> _handleReload() async {
    final onReload = widget.onReload;
    if (onReload == null) return;
    try {
      await onReload();
    } catch (error, stackTrace) {
      widget.onError?.call(error, stackTrace, ChatErrorSource.reload);
    }
  }

  Widget _buildBody(BuildContext context) {
    final controller = widget.controller;
    final state = controller.loadState;

    if (state == ChatLoadState.loading ||
        (state == ChatLoadState.initial && controller.length == 0)) {
      return _safeStateBuild(
        () =>
            widget.loadingBuilder?.call(context) ??
            ChatLoadingView(strings: widget.strings),
        fallback: ChatLoadingView(strings: widget.strings),
      );
    }

    if (state == ChatLoadState.error) {
      final reloadCallback = widget.onReload == null
          ? null
          : () => unawaited(_handleReload());
      return _safeStateBuild(
        () =>
            widget.errorBuilder?.call(
              context,
              controller.error,
              reloadCallback,
            ) ??
            ChatErrorView(
              strings: widget.strings,
              failure: controller.error,
              onReload: reloadCallback,
            ),
        fallback: ChatErrorView(
          strings: widget.strings,
          onReload: reloadCallback,
        ),
      );
    }

    if (controller.length == 0) {
      return _safeStateBuild(
        () =>
            widget.emptyBuilder?.call(context) ??
            ChatEmptyView(strings: widget.strings),
        fallback: ChatEmptyView(strings: widget.strings),
      );
    }

    return MessageList(
      controller: controller,
      currentUserId: widget.currentUserId,
      strings: widget.strings,
      groupingWindow: widget.groupingWindow,
      loadOlderThreshold: widget.loadOlderThreshold,
      scrollToBottomSignal: _scrollToBottomSignal,
      onLoadOlder: widget.onLoadOlder,
      unreadDividerBuilder: widget.unreadDividerBuilder,
      messageBuilders: widget.messageBuilders,
      unknownMessageBuilder: widget.unknownMessageBuilder,
      avatarBuilder: widget.avatarBuilder,
      bubbleBuilder: widget.bubbleBuilder,
      dateSeparatorBuilder: widget.dateSeparatorBuilder,
      dateFormatter: widget.dateFormatter,
      timeFormatter: widget.timeFormatter,
      onRetry: widget.onRetry == null
          ? null
          : (msg) => unawaited(_handleRetry(msg)),
      onError: widget.onError,
    );
  }

  Widget _safeStateBuild(
    Widget Function() builder, {
    required Widget fallback,
  }) {
    try {
      return builder();
    } catch (error, stackTrace) {
      widget.onError?.call(error, stackTrace, ChatErrorSource.builder);
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedTheme = widget.theme ?? ChatTheme.of(context);
    final baseTheme = Theme.of(context);
    final existingExtensions = Map<Object, ThemeExtension<dynamic>>.from(
      baseTheme.extensions,
    )..[ChatTheme] = resolvedTheme;

    return Theme(
      data: baseTheme.copyWith(extensions: existingExtensions.values),
      child: Material(
        color: resolvedTheme.backgroundColor,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxContentWidth = resolvedTheme.maxContentWidth;
              final content = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (_isOffline)
                    _safeStateBuild(
                      () =>
                          widget.offlineBannerBuilder?.call(context) ??
                          ChatOfflineBanner(strings: widget.strings),
                      fallback: ChatOfflineBanner(strings: widget.strings),
                    ),
                  Expanded(child: _buildBody(context)),
                  widget.composerBuilder != null
                      ? _safeStateBuild(
                          () => widget.composerBuilder!(
                            context,
                            widget.onSend == null ? null : _handleSend,
                            widget.enabled,
                          ),
                          fallback: MessageComposer(
                            controller: widget.controller,
                            strings: widget.strings,
                            onSend: widget.onSend == null ? null : _handleSend,
                            onError: widget.onError,
                            enabled: widget.enabled,
                          ),
                        )
                      : MessageComposer(
                          controller: widget.controller,
                          strings: widget.strings,
                          onSend: widget.onSend == null ? null : _handleSend,
                          onError: widget.onError,
                          enabled: widget.enabled,
                        ),
                ],
              );

              if (constraints.hasBoundedWidth &&
                  constraints.maxWidth > maxContentWidth) {
                return Center(
                  child: SizedBox(width: maxContentWidth, child: content),
                );
              }
              return content;
            },
          ),
        ),
      ),
    );
  }
}
