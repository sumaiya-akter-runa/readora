import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/network_error.dart';
import '../../core/theme/app_theme.dart';

/// One place that turns any login / sign-up / reset error into a calm sentence.
String authErrorMessage(BuildContext context, Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return context.tr('auth_wrong');
    if (m.contains('already registered') || m.contains('already been registered')) {
      return context.tr('auth_exists');
    }
    if (m.contains('not confirmed')) return context.tr('auth_unconfirmed');
    if (m.contains('rate limit') || m.contains('too many') || m.contains('seconds')) {
      return context.tr('auth_rate');
    }
    if (m.contains('password')) return context.tr('short_password');
    return context.tr('net_other_msg');
  }
  final issue = classifyError(e);
  if (issue == NetIssue.offline || issue == NetIssue.timeout) {
    return context.tr('net_offline_snack');
  }
  return context.tr('net_other_msg');
}

/// Red (error) or green (info) message box shown above the main button.
class AuthBanner extends StatelessWidget {
  const AuthBanner({super.key, required this.message, this.error = true});
  final String message;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final color = error ? const Color(0xFFE5484D) : AppColors.success;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(error ? Icons.error_outline : Icons.check_circle_outline,
              size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(message, style: const TextStyle(fontSize: 13, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

/// Three-bar password strength meter (weak / fair / strong).
class PasswordMeter extends StatelessWidget {
  const PasswordMeter({super.key, required this.password});
  final String password;

  int get _level {
    final p = password;
    if (p.length < 6) return 1;
    var points = 0;
    if (p.length >= 8) points++;
    if (RegExp(r'[0-9]').hasMatch(p) && RegExp(r'[A-Za-z]').hasMatch(p)) points++;
    if (RegExp(r'[^A-Za-z0-9]').hasMatch(p) ||
        (RegExp(r'[A-Z]').hasMatch(p) && RegExp(r'[a-z]').hasMatch(p))) {
      points++;
    }
    if (points == 0) return 1;
    return points == 1 ? 2 : 3;
  }

  @override
  Widget build(BuildContext context) {
    if (password.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 6, left: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(context.tr('au_pw_hint'),
              style: TextStyle(color: context.muted, fontSize: 12)),
        ),
      );
    }
    final level = _level;
    final color = level == 1
        ? const Color(0xFFE5484D)
        : level == 2
            ? AppColors.premiumGold
            : AppColors.success;
    final label = context
        .tr(level == 1 ? 'au_str_weak' : level == 2 ? 'au_str_fair' : 'au_str_strong');
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 4, right: 4),
      child: Row(
        children: [
          for (var i = 1; i <= 3; i++)
            Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                decoration: BoxDecoration(
                  color: i <= level
                      ? color
                      : context.cs.onSurface.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          const SizedBox(width: 12),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
