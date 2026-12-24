import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../config/chat_theme.dart';

/// Wraps a message row to support swipe-to-reply, automatically mirrored for
/// right-to-left locales.
///
/// Designed to avoid fighting:
/// - **Vertical scrolling:** uses horizontal drag recognition only.
/// - **System back gestures:** ignores drags starting within
///   [edgeExclusionWidth] pixels of the viewport's left or right edge.
/// - **Text selection:** disabled when [enabled] is `false`.
class SwipeToReply extends StatefulWidget {
  /// Creates a swipe-to-reply gesture wrapper around [child].
  const SwipeToReply({
    super.key,
    required this.child,
    required this.onReply,
    required this.enabled,
    this.triggerDistance = 56.0,
    this.maxDragDistance = 76.0,
    this.edgeExclusionWidth = 24.0,
  });

  /// Row content to translate horizontally during a swipe.
  final Widget child;

  /// Invoked when the user swipes past [triggerDistance] and releases.
  final VoidCallback onReply;

  /// Whether swipe-to-reply is active for this row.
  final bool enabled;

  /// Horizontal distance required to arm and trigger the reply callback.
  final double triggerDistance;

  /// Maximum visual slide offset in logical pixels.
  final double maxDragDistance;

  /// Margin from left and right screen edges reserved for system back gestures.
  final double edgeExclusionWidth;

  @override
  State<SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<SwipeToReply>
    with SingleTickerProviderStateMixin {
  late final AnimationController _snapBackController;
  double _dragOffset = 0.0;
  double _snapStartOffset = 0.0;
  double? _pointerDownLocalX;
  bool _dragArmed = false;
  bool _didHaptic = false;

  @override
  void initState() {
    super.initState();
    _snapBackController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 180),
        )..addListener(() {
          if (!mounted) return;
          final curved = Curves.easeOutCubic.transform(
            _snapBackController.value,
          );
          setState(() {
            _dragOffset = _snapStartOffset * (1.0 - curved);
          });
        });
  }

  @override
  void dispose() {
    _snapBackController.dispose();
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    _pointerDownLocalX = event.localPosition.dx;
  }

  void _handleDragStart(DragStartDetails details) {
    final box = context.findRenderObject() as RenderBox?;
    final width = box?.hasSize ?? false
        ? box!.size.width
        : MediaQuery.sizeOf(context).width;
    final x = _pointerDownLocalX ?? details.localPosition.dx;
    if (x <= widget.edgeExclusionWidth ||
        x >= width - widget.edgeExclusionWidth) {
      _dragArmed = false;
      return;
    }
    _snapBackController.stop();
    _dragArmed = true;
    _didHaptic = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!_dragArmed) return;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final delta = isRtl ? -details.delta.dx : details.delta.dx;
    final next = (_dragOffset + delta).clamp(0.0, widget.maxDragDistance);
    if (next == _dragOffset) return;

    if (next >= widget.triggerDistance && !_didHaptic) {
      _didHaptic = true;
      HapticFeedback.selectionClick();
    } else if (next < widget.triggerDistance && _didHaptic) {
      _didHaptic = false;
    }

    setState(() => _dragOffset = next);
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_dragArmed) return;
    _dragArmed = false;
    final triggered = _dragOffset >= widget.triggerDistance;
    _snapBack();
    if (triggered) {
      widget.onReply();
    }
  }

  void _handleDragCancel() {
    _dragArmed = false;
    _snapBack();
  }

  void _snapBack() {
    if (_dragOffset == 0.0) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() => _dragOffset = 0.0);
      return;
    }
    _snapStartOffset = _dragOffset;
    _snapBackController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) {
      return widget.child;
    }

    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final theme = ChatTheme.of(context);
    final progress = (_dragOffset / widget.triggerDistance).clamp(0.0, 1.0);
    final visualDx = isRtl ? -_dragOffset : _dragOffset;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _handlePointerDown,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: _handleDragStart,
        onHorizontalDragUpdate: _handleDragUpdate,
        onHorizontalDragEnd: _handleDragEnd,
        onHorizontalDragCancel: _handleDragCancel,
        child: Stack(
          alignment: isRtl ? Alignment.centerRight : Alignment.centerLeft,
          children: <Widget>[
            if (_dragOffset > 2)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 16),
                child: Opacity(
                  opacity: progress,
                  child: Transform.scale(
                    scale: 0.75 + (0.25 * progress),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.resolvedQuoteBackgroundColor,
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Icon(
                          Icons.reply_rounded,
                          size: 18,
                          color: theme.resolvedReplyAccentColor,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Transform.translate(
              offset: Offset(visualDx, 0),
              child: widget.child,
            ),
          ],
        ),
      ),
    );
  }
}
