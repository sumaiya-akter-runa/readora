import 'dart:async';
import 'dart:io';

/// What went wrong, in terms a reader understands.
enum NetIssue { offline, timeout, server, badFile, premium, other }

/// Thrown when someone opens a premium book without an active subscription.
class PremiumRequiredException implements Exception {
  const PremiumRequiredException();
  @override
  String toString() => 'Premium required';
}

NetIssue classifyError(Object e) {
  if (e is SocketException || e is HandshakeException) return NetIssue.offline;
  if (e is TimeoutException) return NetIssue.timeout;
  if (e is PremiumRequiredException) return NetIssue.premium;
  if (e is FormatException) return NetIssue.badFile;
  final s = e.toString();
  if (s.contains('SocketException') ||
      s.contains('Failed host lookup') ||
      s.contains('Network is unreachable') ||
      s.contains('ClientException')) {
    return NetIssue.offline;
  }
  if (s.contains('HTTP ')) return NetIssue.server;
  return NetIssue.other;
}

/// Translation keys (see strings.dart) for the title and message of an issue.
String netTitleKey(NetIssue i) => switch (i) {
      NetIssue.offline => 'net_offline_title',
      NetIssue.timeout => 'net_timeout_title',
      NetIssue.server => 'net_server_title',
      NetIssue.badFile => 'net_file_title',
      NetIssue.premium => 'net_premium_title',
      NetIssue.other => 'net_other_title',
    };

String netMessageKey(NetIssue i) => switch (i) {
      NetIssue.offline => 'net_offline_msg',
      NetIssue.timeout => 'net_timeout_msg',
      NetIssue.server => 'net_server_msg',
      NetIssue.badFile => 'net_file_msg',
      NetIssue.premium => 'net_premium_msg',
      NetIssue.other => 'net_other_msg',
    };
