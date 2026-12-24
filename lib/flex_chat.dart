/// A backend-agnostic Flutter chat UI package.
///
/// The host app owns networking, storage, authentication, sockets, retries,
/// and the [ChatController] lifecycle. `flex_chat` renders immutable messages
/// and delivery states with built-in accessibility, localization, and
/// responsive layout support.
library;

export 'src/config/chat_builders.dart';
export 'src/config/chat_message_actions.dart';
export 'src/config/chat_strings.dart';
export 'src/config/chat_theme.dart';
export 'src/config/date_grouping.dart';
export 'src/controller/chat_controller.dart';
export 'src/models/chat_draft.dart';
export 'src/models/chat_failure.dart';
export 'src/models/chat_message.dart';
export 'src/models/chat_message_action.dart';
export 'src/models/chat_message_status.dart';
export 'src/models/chat_reply_reference.dart';
export 'src/models/chat_state.dart';
export 'src/models/chat_user.dart';
export 'src/widgets/chat_view.dart';
export 'src/widgets/date_separator.dart';
export 'src/widgets/jump_to_latest_button.dart';
export 'src/widgets/load_older_header.dart';
export 'src/widgets/message_action_trigger.dart';
export 'src/widgets/message_actions_sheet.dart';
export 'src/widgets/message_bubble.dart';
export 'src/widgets/message_composer.dart';
export 'src/widgets/message_list.dart';
export 'src/widgets/message_row.dart';
export 'src/widgets/message_status_indicator.dart';
export 'src/widgets/reply_preview_bar.dart';
export 'src/widgets/reply_quote.dart';
export 'src/widgets/state_views.dart';
export 'src/widgets/swipe_to_reply.dart';
export 'src/widgets/unread_divider.dart';
