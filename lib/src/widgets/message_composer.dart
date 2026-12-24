import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../config/chat_builders.dart';
import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../controller/chat_controller.dart';
import '../models/chat_draft.dart';
import '../models/chat_message.dart';
import '../models/chat_reply_reference.dart';
import '../models/chat_state.dart';
import 'reply_preview_bar.dart';

/// Multiline message composer with draft retention, reply/edit preview bars,
/// double-send protection, visible focus rings, and Enter-to-send on web and
/// desktop.
class MessageComposer extends StatefulWidget {
  /// Creates a composer bound to [controller].
  const MessageComposer({
    super.key,
    required this.controller,
    required this.strings,
    this.onSend,
    this.onEdit,
    this.onError,
    this.enabled = true,
  });

  /// Controller storing the retained draft, reply, and edit state across
  /// rebuilds and resizes.
  final ChatController controller;

  /// Localized copy and accessibility labels.
  final ChatStrings strings;

  /// Callback invoked with the submitted [ChatDraft].
  final FutureOr<void> Function(ChatDraft draft)? onSend;

  /// Callback invoked when saving edits to an existing message.
  final FutureOr<void> Function(ChatMessage message, String newText)? onEdit;

  /// Optional error callback when [onSend] or [onEdit] throws or rejects.
  final ChatErrorCallback? onError;

  /// Whether input and sending are enabled.
  final bool enabled;

  @override
  State<MessageComposer> createState() => _MessageComposerState();
}

class _MessageComposerState extends State<MessageComposer> {
  late final TextEditingController _textController;
  late final FocusNode _focusNode;
  bool _isSyncingFromController = false;
  bool _isSubmitting = false;
  String? _sendError;
  ChatReplyReference? _lastReplyTo;
  ChatMessage? _lastEditingMessage;
  int _clientSequence = 0;

  bool get _enterSends =>
      kIsWeb ||
      (defaultTargetPlatform != TargetPlatform.android &&
          defaultTargetPlatform != TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _lastReplyTo = widget.controller.replyTo;
    _lastEditingMessage = widget.controller.editingMessage;
    _textController = TextEditingController(text: widget.controller.draft);
    _textController.addListener(_handleTextChanged);
    _focusNode = FocusNode(onKeyEvent: _handleKeyEvent);
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant MessageComposer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      widget.controller.addListener(_handleControllerChanged);
      _lastReplyTo = widget.controller.replyTo;
      _lastEditingMessage = widget.controller.editingMessage;
      _syncTextFromController();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    _textController.removeListener(_handleTextChanged);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleTextChanged() {
    if (_isSyncingFromController) return;
    final text = _textController.text;
    widget.controller.setDraft(text);
    if (_sendError != null && text.isNotEmpty) {
      setState(() => _sendError = null);
    } else {
      // Refresh send-button enabled state when crossing empty/non-empty.
      setState(() {});
    }
  }

  void _handleControllerChanged() {
    final replyChanged = widget.controller.replyTo != _lastReplyTo;
    final editingChanged =
        widget.controller.editingMessage != _lastEditingMessage;
    _lastReplyTo = widget.controller.replyTo;
    _lastEditingMessage = widget.controller.editingMessage;
    _syncTextFromController();
    if ((replyChanged || editingChanged) && mounted) {
      setState(() {
        if (editingChanged) _sendError = null;
      });
    }
  }

  void _syncTextFromController() {
    final desired = widget.controller.draft;
    if (_textController.text == desired) return;
    _isSyncingFromController = true;
    _textController.value = TextEditingValue(
      text: desired,
      selection: TextSelection.collapsed(offset: desired.length),
    );
    _isSyncingFromController = false;
    if (mounted) {
      setState(() {});
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!_enterSends || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;
    final isEnter =
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter;
    if (!isEnter) {
      return KeyEventResult.ignored;
    }

    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isShiftPressed ||
        keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed) {
      return KeyEventResult.ignored;
    }

    unawaited(_submit());
    return KeyEventResult.handled;
  }

  String _nextClientId() {
    _clientSequence += 1;
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    return 'local-$timestamp-$_clientSequence';
  }

  Future<void> _submit() async {
    if (!widget.enabled || _isSubmitting) {
      return;
    }

    final text = _textController.text;
    if (text.trim().isEmpty) {
      return;
    }

    final editingMessage = widget.controller.editingMessage;
    if (editingMessage != null) {
      final onEdit = widget.onEdit;
      if (onEdit == null) return;
      setState(() {
        _isSubmitting = true;
        _sendError = null;
      });
      try {
        await onEdit(editingMessage, text);
        if (!mounted) return;
        widget.controller.finishEditing();
        setState(() {
          _isSubmitting = false;
        });
      } catch (error, stackTrace) {
        widget.onError?.call(error, stackTrace, ChatErrorSource.edit);
        if (!mounted) return;
        setState(() {
          _isSubmitting = false;
          _sendError = widget.strings.editError;
        });
      }
      return;
    }

    if (widget.onSend == null) {
      return;
    }

    final draft = ChatDraft(
      text: text,
      clientId: _nextClientId(),
      replyTo: widget.controller.replyTo,
    );
    setState(() {
      _isSubmitting = true;
      _sendError = null;
    });

    try {
      await widget.onSend!(draft);
      if (!mounted) return;
      _isSyncingFromController = true;
      _textController.clear();
      _isSyncingFromController = false;
      widget.controller.clearDraft();
      widget.controller.clearReplyTo();
      setState(() {
        _isSubmitting = false;
      });
    } catch (error, stackTrace) {
      widget.onError?.call(error, stackTrace, ChatErrorSource.send);
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _sendError = widget.strings.sendError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final editingMessage = widget.controller.editingMessage;
    final isEditing = editingMessage != null;
    final actionLabel = isEditing
        ? widget.strings.saveEditLabel
        : widget.strings.sendLabel;
    final canSend =
        widget.enabled &&
        !_isSubmitting &&
        (isEditing ? widget.onEdit != null : widget.onSend != null) &&
        _textController.text.trim().isNotEmpty;

    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: theme.composerBorderColor, width: 1.2),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide(color: theme.composerFocusBorderColor, width: 2.0),
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.composerBackgroundColor,
        border: Border(
          top: BorderSide(color: theme.composerBorderColor, width: 0.75),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (isEditing)
              ReplyPreviewBar(
                title: widget.strings.editingLabel,
                previewText: editingMessage.semanticText ?? '',
                icon: Icons.edit_outlined,
                strings: widget.strings,
                onCancel: widget.controller.cancelEditing,
              )
            else if (widget.controller.replyTo != null)
              ReplyPreviewBar(
                title:
                    '${widget.strings.replyingToLabel} ${widget.controller.replyTo!.senderName}',
                previewText: widget.controller.replyTo!.previewText,
                icon: Icons.reply_rounded,
                strings: widget.strings,
                onCancel: widget.controller.clearReplyTo,
              ),
            if (_sendError != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Semantics(
                  liveRegion: true,
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.error_outline,
                        size: 16,
                        color: theme.statusFailedColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _sendError!,
                          style: (theme.metaTextStyle ?? textTheme.bodySmall)
                              ?.copyWith(color: theme.statusFailedColor),
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: IconButton(
                          tooltip: widget.strings.dismissLabel,
                          onPressed: () => setState(() => _sendError = null),
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: theme.statusFailedColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Semantics(
                    label: widget.strings.inputLabel,
                    hint: _enterSends
                        ? widget.strings.composerShortcutHint
                        : null,
                    textField: true,
                    child: TextField(
                      controller: _textController,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      minLines: 1,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      style: (theme.messageTextStyle ?? textTheme.bodyLarge)
                          ?.copyWith(color: theme.composerTextColor),
                      decoration: InputDecoration(
                        hintText: widget.strings.inputHint,
                        hintStyle: TextStyle(color: theme.composerHintColor),
                        filled: true,
                        fillColor: theme.composerSurfaceColor,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: border,
                        enabledBorder: border,
                        focusedBorder: focusedBorder,
                        disabledBorder: border,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  enabled: canSend,
                  label: actionLabel,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Tooltip(
                      message: actionLabel,
                      child: Material(
                        color: canSend
                            ? theme.sendButtonBackgroundColor
                            : theme.composerBorderColor,
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: canSend ? () => unawaited(_submit()) : null,
                          customBorder: const CircleBorder(),
                          focusColor: theme.composerFocusBorderColor.withValues(
                            alpha: 0.25,
                          ),
                          child: Center(
                            child: _isSubmitting
                                ? SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: theme.sendButtonForegroundColor,
                                    ),
                                  )
                                : Icon(
                                    isEditing
                                        ? Icons.check_rounded
                                        : Icons.send_rounded,
                                    size: 20,
                                    color: canSend
                                        ? theme.sendButtonForegroundColor
                                        : theme.metaTextColor,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
