import 'package:material_ui/material_ui.dart';

import '../config/chat_strings.dart';
import '../config/chat_theme.dart';
import '../config/date_grouping.dart';

/// Displays a centered pill separator between calendar days.
class DateSeparator extends StatelessWidget {
  /// Creates a date separator for [date].
  const DateSeparator({
    super.key,
    required this.date,
    required this.strings,
    this.customLabel,
  });

  /// Calendar date represented by this separator.
  final DateTime date;

  /// Localized string table used for `Today` / `Yesterday` labels.
  final ChatStrings strings;

  /// Optional pre-formatted label supplied by `ChatView.dateFormatter`.
  final String? customLabel;

  @override
  Widget build(BuildContext context) {
    final theme = ChatTheme.of(context);
    final textTheme = Theme.of(context).textTheme;
    final label = customLabel ?? _defaultLabel(date, strings);

    final style = (theme.dateTextStyle ?? textTheme.labelMedium)?.copyWith(
      color: theme.dateSeparatorTextColor,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Center(
        child: Semantics(
          header: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: theme.dateSeparatorBackgroundColor,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(label, textAlign: TextAlign.center, style: style),
          ),
        ),
      ),
    );
  }

  static String _defaultLabel(DateTime date, ChatStrings strings) {
    final now = DateTime.now();
    final local = date.toLocal();
    if (isSameCalendarDay(local, now)) {
      return strings.todayLabel;
    }
    if (isSameCalendarDay(local, now.subtract(const Duration(days: 1)))) {
      return strings.yesterdayLabel;
    }
    final month = _months[local.month - 1];
    if (local.year == now.year) {
      return '$month ${local.day}';
    }
    return '$month ${local.day}, ${local.year}';
  }

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
}
