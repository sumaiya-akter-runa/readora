import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/common.dart';
import 'auth_widgets.dart';

enum _Step { email, code, done }

/// Forgot password in three calm steps: email -> code + new password -> done.
/// No web page or deep link is needed: the email carries a code
/// (see supabase/README.md). Pops with `true` when the password was changed
/// (the person is then logged in).
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key, this.email = ''});
  final String email;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailForm = GlobalKey<FormState>();
  final _codeForm = GlobalKey<FormState>();
  late final TextEditingController _email =
      TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  _Step _step = _Step.email;
  bool _busy = false;
  bool _hide = true;
  String? _error;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    _code.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _cooldown--);
      if (_cooldown <= 0) t.cancel();
    });
  }

  Future<void> _sendCode({bool resend = false}) async {
    if (!resend && !_emailForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (!appAuth.useServer) {
      setState(() => _error = context.tr('reset_sent')); // demo mode
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await appAuth.sendResetCode(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _busy = false;
        _step = _Step.code;
      });
      _startCooldown();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = authErrorMessage(context, e);
      });
    }
  }

  Future<void> _reset() async {
    if (!_codeForm.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await appAuth.resetWithCode(
        email: _email.text.trim(),
        code: _code.text.trim(),
        newPassword: _pass.text,
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _step = _Step.done;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e is AuthException
            ? context.tr('reset_failed')
            : authErrorMessage(context, e);
      });
    }
  }

  Widget _spinner() => const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
      );

  Widget _emailStep() {
    return Form(
      key: _emailForm,
      child: Column(
        key: const ValueKey('email'),
        children: [
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            onFieldSubmitted: (_) => _sendCode(),
            decoration: appInput(context,
                label: context.tr('email'), icon: Icons.mail_outline),
            validator: (v) {
              final s = v?.trim() ?? '';
              final ok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
              return ok ? null : context.tr('invalid_email');
            },
          ),
          const SizedBox(height: 18),
          if (_error != null) ...[
            AuthBanner(message: _error!),
            const SizedBox(height: 14),
          ],
          ElevatedButton(
            onPressed: _busy ? null : () => _sendCode(),
            child: _busy ? _spinner() : Text(context.tr('reset_send')),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('au_back_login')),
          ),
        ],
      ),
    );
  }

  Widget _codeStep() {
    final eye = IconButton(
      icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, size: 20),
      onPressed: () => setState(() => _hide = !_hide),
    );
    return Form(
      key: _codeForm,
      child: Column(
        key: const ValueKey('code'),
        children: [
          TextFormField(
            controller: _code,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 10,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
                fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: 8),
            decoration: appInput(context, label: context.tr('reset_code'))
                .copyWith(counterText: ''),
            validator: (v) => (v == null || v.trim().length < 6)
                ? context.tr('au_code_invalid')
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _pass,
            obscureText: _hide,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            decoration: appInput(context,
                label: context.tr('new_password'),
                icon: Icons.lock_outline,
                suffix: eye),
            validator: (v) => (v == null || v.length < 6)
                ? context.tr('short_password')
                : null,
          ),
          PasswordMeter(password: _pass.text),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirm,
            obscureText: _hide,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _reset(),
            autofillHints: const [AutofillHints.newPassword],
            decoration: appInput(context,
                label: context.tr('au_confirm_password'),
                icon: Icons.lock_reset),
            validator: (v) =>
                v == _pass.text ? null : context.tr('au_mismatch'),
          ),
          const SizedBox(height: 18),
          if (_error != null) ...[
            AuthBanner(message: _error!),
            const SizedBox(height: 14),
          ],
          ElevatedButton(
            onPressed: _busy ? null : _reset,
            child: _busy ? _spinner() : Text(context.tr('au_update_password')),
          ),
          const SizedBox(height: 8),
          if (_cooldown > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '${context.tr('au_resend_in')} ${context.digits(_cooldown)}',
                style: TextStyle(color: context.muted),
              ),
            )
          else
            TextButton(
              onPressed: _busy ? null : () => _sendCode(resend: true),
              child: Text(context.tr('au_resend')),
            ),
          TextButton(
            onPressed: () => setState(() {
              _step = _Step.email;
              _error = null;
            }),
            child: Text(context.tr('au_change_email')),
          ),
        ],
      ),
    );
  }

  Widget _doneStep() {
    return Column(
      key: const ValueKey('done'),
      children: [
        ElevatedButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.tr('au_continue')),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final icon = switch (_step) {
      _Step.email => Icons.lock_reset,
      _Step.code => Icons.mark_email_read_outlined,
      _Step.done => Icons.check_circle_outline,
    };
    final color = _step == _Step.done ? AppColors.success : AppColors.violet;
    final title = switch (_step) {
      _Step.email => context.tr('au_forgot_title'),
      _Step.code => context.tr('au_code_title'),
      _Step.done => context.tr('au_done_title'),
    };
    final subtitle = switch (_step) {
      _Step.email => context.tr('au_forgot_sub'),
      _Step.code => '${context.tr('au_code_sub')} ${_email.text.trim()}',
      _Step.done => context.tr('au_done_sub'),
    };

    return PopScope(
      canPop: _step != _Step.done,
      onPopInvokedWithResult: (didPop, _) {
        // after success, going back still means "you are logged in"
        if (!didPop && _step == _Step.done) Navigator.pop(context, true);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(context.tr('reset_title'))),
        body: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: color.withOpacity(0.12),
                  ),
                  child: Icon(icon, size: 42, color: color),
                ),
                const SizedBox(height: 20),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.muted, height: 1.45),
                ),
                const SizedBox(height: 26),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: switch (_step) {
                    _Step.email => _emailStep(),
                    _Step.code => _codeStep(),
                    _Step.done => _doneStep(),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
