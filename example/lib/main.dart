import 'dart:async';

import 'package:flex_chat/flex_chat.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_chat_repository.dart';

void main() {
  runApp(const FlexChatExampleApp());
}

/// Interactive demo app showcasing `flex_chat` themes, RTL, offline mode,
/// slow network simulation, replies, message actions, edits, deletes, and a
/// 10,000-message mode.
class FlexChatExampleApp extends StatefulWidget {
  const FlexChatExampleApp({super.key});

  @override
  State<FlexChatExampleApp> createState() => _FlexChatExampleAppState();
}

class _FlexChatExampleAppState extends State<FlexChatExampleApp> {
  static const _me = ChatUser(id: 'me', displayName: 'You');
  static const _peer = ChatUser(id: 'alice', displayName: 'Anila Menon');

  late final ChatController _controller;
  late final FakeChatRepository _repo;

  bool _darkMode = false;
  bool _rtl = false;
  bool _slowNetwork = false;
  bool _offline = false;
  double? _lastFrameMs;

  @override
  void initState() {
    super.initState();
    _controller = ChatController(loadState: ChatLoadState.loading);
    _repo = FakeChatRepository(
      controller: _controller,
      currentUser: _me,
      peerUser: _peer,
    );
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    unawaited(_repo.loadInitial());
  }

  void _onTimings(List<FrameTiming> timings) {
    if (timings.isEmpty || !mounted) return;
    final ms = timings.last.totalSpan.inMicroseconds / 1000.0;
    if (_lastFrameMs == null || (ms - _lastFrameMs!).abs() > 2.0) {
      setState(() => _lastFrameMs = ms);
    }
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = _darkMode
        ? ThemeData.dark(useMaterial3: true)
              .copyWith(extensions: [ChatTheme.dark()])
        : ThemeData.light(useMaterial3: true)
              .copyWith(extensions: [ChatTheme.light()]);

    return MaterialApp(
      title: 'flex_chat Example',
      theme: theme,
      home: Directionality(
        textDirection: _rtl ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          appBar: AppBar(
            title: Text(
              _lastFrameMs == null
                  ? 'flex_chat Demo'
                  : 'flex_chat (${_lastFrameMs!.toStringAsFixed(1)} ms)',
            ),
            actions: [
              IconButton(
                tooltip: _darkMode ? 'Light mode' : 'Dark mode',
                icon: Icon(_darkMode ? Icons.light_mode : Icons.dark_mode),
                onPressed: () => setState(() => _darkMode = !_darkMode),
              ),
              IconButton(
                tooltip: _rtl ? 'Switch to LTR' : 'Switch to RTL',
                icon: const Icon(Icons.format_textdirection_r_to_l),
                onPressed: () => setState(() => _rtl = !_rtl),
              ),
              PopupMenuButton<String>(
                tooltip: 'Simulation controls',
                onSelected: (action) {
                  switch (action) {
                    case 'offline':
                      setState(() => _offline = !_offline);
                      _repo.setOffline(_offline);
                    case 'slow':
                      setState(() => _slowNetwork = !_slowNetwork);
                      _repo.slowNetwork = _slowNetwork;
                    case 'fail_send':
                      _repo.failNextSend = true;
                    case 'fail_edit':
                      _repo.failNextEdit = true;
                    case 'fail_delete':
                      _repo.failNextDelete = true;
                    case 'fail_page':
                      _repo.failNextPageLoad = true;
                    case 'fail_quote':
                      _repo.failNextRequestMessage = true;
                    case 'incoming':
                      _repo.simulateIncoming();
                    case 'incoming_ml':
                      _repo.simulateIncoming(malayalam: true);
                    case 'load_10k':
                      _repo.loadTenThousand();
                    case 'load_error':
                      unawaited(_repo.loadInitial(fail: true));
                    case 'empty':
                      _controller.replaceAll(const [], hasMoreOlder: false);
                      _controller.setLoadState(ChatLoadState.ready);
                  }
                },
                itemBuilder: (context) => [
                  CheckedPopupMenuItem(
                    value: 'offline',
                    checked: _offline,
                    child: const Text('Offline mode'),
                  ),
                  CheckedPopupMenuItem(
                    value: 'slow',
                    checked: _slowNetwork,
                    child: const Text('Slow network'),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'fail_send',
                    child: Text('Fail next send'),
                  ),
                  const PopupMenuItem(
                    value: 'fail_edit',
                    child: Text('Fail next edit'),
                  ),
                  const PopupMenuItem(
                    value: 'fail_delete',
                    child: Text('Fail next delete'),
                  ),
                  const PopupMenuItem(
                    value: 'fail_page',
                    child: Text('Fail next older-page load'),
                  ),
                  const PopupMenuItem(
                    value: 'fail_quote',
                    child: Text('Fail next quoted-message fetch'),
                  ),
                  const PopupMenuItem(
                    value: 'incoming',
                    child: Text('Simulate incoming message'),
                  ),
                  const PopupMenuItem(
                    value: 'incoming_ml',
                    child: Text('Simulate Malayalam message'),
                  ),
                  const PopupMenuItem(
                    value: 'load_10k',
                    child: Text('Load 10,000 messages'),
                  ),
                  const PopupMenuItem(
                    value: 'load_error',
                    child: Text('Show full error state'),
                  ),
                  const PopupMenuItem(
                    value: 'empty',
                    child: Text('Show empty state'),
                  ),
                ],
              ),
            ],
          ),
          body: ChatView(
            controller: _controller,
            currentUserId: _me.id,
            onSend: _repo.send,
            onRetry: _repo.retry,
            onLoadOlder: _repo.loadOlder,
            onReload: _repo.loadInitial,
            onRequestMessage: _repo.requestMessage,
            onEdit: _repo.edit,
            onDelete: _repo.delete,
            canEdit: (message) => message.sender.id == _me.id,
            canDelete: (message) => message.sender.id == _me.id,
            messageActionsBuilder: (message, defaultActions) {
              return [
                ...defaultActions,
                ChatMessageAction(
                  id: 'log_id',
                  label: 'Log message ID',
                  icon: Icons.tag,
                  onSelected: (context, msg) {
                    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                      SnackBar(content: Text('Message ID: ${msg.id}')),
                    );
                  },
                ),
              ];
            },
            onError: (error, _, source) {
              debugPrint('ChatView caught $source error: $error');
            },
          ),
        ),
      ),
    );
  }
}
