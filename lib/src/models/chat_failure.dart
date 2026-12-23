import 'package:flutter/foundation.dart';

/// A safe, user-displayable failure descriptor.
///
/// Hosts should pass sanitized messages here rather than raw exception strings
/// or stack traces.
@immutable
final class ChatFailure {
  /// Creates a safe failure descriptor with a human-readable [message].
  const ChatFailure({required this.message, this.code});

  /// Safe text that may be presented directly to end users.
  final String message;

  /// Optional machine-readable error code for host diagnostics.
  final String? code;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChatFailure &&
        other.message == message &&
        other.code == code;
  }

  @override
  int get hashCode => Object.hash(message, code);

  @override
  String toString() => 'ChatFailure(code: $code, message: $message)';
}
