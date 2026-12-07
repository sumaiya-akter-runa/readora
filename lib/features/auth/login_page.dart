import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/l10n/strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/animated_gradient_box.dart';
import '../../shared/widgets/common.dart';
import '../settings/legal_page.dart';
import 'auth_widgets.dart';
import 'forgot_password_page.dart';

/// Log in / Sign up with Supabase Auth (email + password). Without Supabase keys
/// the old demo login is used. Pops with `true` when the person is logged in.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.startWithSignup = false});
  final bool startWithSignup;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  late bool _signup = widget.startWithSignup;
  bool _hide = true;
  bool _busy = false;
  bool _agree = false;
  String? _error;
  String? _info;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    // closes this page when a login finishes, also when it finishes in the browser (Google)
    appAuth.addListener(_onAuth);
  }

  void _onAuth() {
    if (!mounted || appAuth.user == null) return;
    // only when this page is the visible one (not while the forgot-password page is on top)
    if (ModalRoute.of(context)?.isCurrent != true) return;
    _finish();
  }

  void _finish() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.pop(context, true);
  }

  @override
  void dispose() {
    appAuth.removeListener(_onAuth);
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _setMode(bool signup) {
    if (_signup == signup) return;
    setState(() {
      _signup = signup;
      _error = null;
      _info = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _error = null;
      _info = null;
    });
    final valid = _form.currentState!.validate();
    if (_signup && !_agree) {
      setState(() => _error = context.tr('au_agree_required'));
      return;
    }
    if (!valid) return;
    setState(() => _busy = true);
    try {
      if (_signup) {
        final signedIn = await appAuth.signUp(
            _name.text.trim(), _email.text.trim(), _pass.text);
        if (!signedIn) {
          // the project asks for email confirmation first
          if (!mounted) return;
          setState(() {
            _busy = false;
            _signup = false;
            _info = context.tr('confirm_email_sent');
          });
          return;
        }
      } else {
        await appAuth.login(_email.text.trim(), _pass.text);
      }
      TextInput.finishAutofillContext();
      _finish();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = authErrorMessage(context, e);
      });
    }
  }

  Future<void> _forgot() async {
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ForgotPasswordPage(email: _email.text.trim()),
      ),
    );
    if (done == true) _finish();
  }

  Future<void> _google() async {
    if (!appAuth.useServer) {
      setState(() => _error = context.tr('google_soon')); // demo mode
      return;
    }
    setState(() => _error = null);
    try {
      await appAuth.signInWithGoogle(); // the browser opens; the page closes by itself
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = authErrorMessage(context, e));
    }
  }

  void _openLegal(String kind) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => LegalPage(kind: kind)),
      );

  Widget _segment(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? context.cs.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.violet : context.muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _legalLink(String label, String kind) => GestureDetector(
        onTap: () => _openLegal(kind),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.violet,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    final eye = IconButton(
      icon: Icon(_hide ? Icons.visibility_off : Icons.visibility, size: 20),
      onPressed: () => setState(() => _hide = !_hide),
    );

    return Scaffold(
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          children: [
            Stack(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: AnimatedGradientBox(
                    borderRadius:
                        const BorderRadius.vertical(bottom: Radius.circular(32)),
                    padding: EdgeInsets.fromLTRB(24, top + 20, 24, 26),
                    child: Column(
                      children: [
                        Container(
                          width: 104,
                          height: 104,
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Lottie.asset(
                            AppAssets.loginAnimation,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 14),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Text(
                            context.tr(_signup ? 'create_account' : 'welcome_back'),
                            key: ValueKey(_signup),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.tr(_signup ? 'au_signup_sub' : 'au_login_sub'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: top + 4,
                  left: 4,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              child: AutofillGroup(
                child: Form(
                  key: _form,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: context.cs.onSurface.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            _segment(context.tr('login'), !_signup,
                                () => _setMode(false)),
                            _segment(context.tr('signup'), _signup,
                                () => _setMode(true)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_signup) ...[
                        TextFormField(
                          controller: _name,
                          textInputAction: TextInputAction.next,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          decoration: appInput(context,
                              label: context.tr('name'),
                              icon: Icons.person_outline),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? context.tr('name_required')
                              : null,
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        decoration: appInput(context,
                            label: context.tr('email'), icon: Icons.mail_outline),
                        validator: (v) {
                          final s = v?.trim() ?? '';
                          final ok =
                              RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s);
                          return ok ? null : context.tr('invalid_email');
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: _hide,
                        onChanged: (_) {
                          if (_signup) setState(() {});
                        },
                        textInputAction:
                            _signup ? TextInputAction.next : TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!_signup) _submit();
                        },
                        autofillHints: [
                          _signup
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        decoration: appInput(
                          context,
                          label: context.tr('password'),
                          icon: Icons.lock_outline,
                          suffix: eye,
                        ),
                        validator: (v) => (v == null || v.length < 6)
                            ? context.tr('short_password')
                            : null,
                      ),
                      if (_signup) ...[
                        PasswordMeter(password: _pass.text),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _confirm,
                          obscureText: _hide,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submit(),
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: appInput(
                            context,
                            label: context.tr('au_confirm_password'),
                            icon: Icons.lock_reset,
                          ),
                          validator: (v) => v == _pass.text
                              ? null
                              : context.tr('au_mismatch'),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: _agree,
                              activeColor: AppColors.violet,
                              visualDensity: VisualDensity.compact,
                              onChanged: (v) =>
                                  setState(() => _agree = v ?? false),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text('${context.tr('au_agree')} ',
                                        style: const TextStyle(fontSize: 13)),
                                    _legalLink(context.tr('terms'), 'terms'),
                                    Text(' ${context.tr('au_and')} ',
                                        style: const TextStyle(fontSize: 13)),
                                    _legalLink(
                                        context.tr('privacy_policy'), 'privacy'),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _forgot,
                            child: Text(context.tr('forgot_password')),
                          ),
                        ),
                      const SizedBox(height: 8),
                      if (_error != null) ...[
                        AuthBanner(message: _error!),
                        const SizedBox(height: 14),
                      ],
                      if (_info != null) ...[
                        AuthBanner(message: _info!, error: false),
                        const SizedBox(height: 14),
                      ],
                      ElevatedButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : Text(context.tr(_signup ? 'signup' : 'login')),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(child: Divider(color: context.hairline)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(context.tr('au_or'),
                                style: TextStyle(color: context.muted)),
                          ),
                          Expanded(child: Divider(color: context.hairline)),
                        ],
                      ),
                      const SizedBox(height: 18),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          side: BorderSide(color: context.hairline),
                        ),
                        onPressed: _busy ? null : _google,
                        icon: const Icon(Icons.g_mobiledata, size: 30),
                        label: Text(context.tr('continue_google')),
                      ),
                      const SizedBox(height: 10),
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(context.tr('continue_guest')),
                      ),
                      if (!appAuth.useServer) ...[
                        const SizedBox(height: 4),
                        Text(
                          context.tr('demo_login_note'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: context.muted, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
