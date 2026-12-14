import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/api_client.dart';
import '../core/api_exception.dart';
import '../core/app_theme.dart';
import '../core/push_notifications.dart';
import '../core/session_store.dart';
import '../core/strings.dart';
import '../models/tenant_user.dart';
import '../widgets/app_logo.dart';
import '../widgets/language_switch.dart';
import '../widgets/primary_button.dart';
import 'admin/admin_shell.dart';
import 'register_screen.dart';
import 'staff_screen.dart';
import 'tenant_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final ApiClient _api = ApiClient();
  final SessionStore _store = SessionStore();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();

  String _language = 'en';
  bool _remember = false;
  bool _busy = false;
  bool _obscure = true;
  String? _formError;
  String? _emailError;
  String? _passwordError;

  AppStrings get _t => AppStrings(_language);

  @override
  void initState() {
    super.initState();
    _loadSavedValues();
  }

  Future<void> _loadSavedValues() async {
    final language = await _store.readLanguage();
    final email = await _store.readRememberedEmail();
    if (!mounted) return;
    setState(() {
      _language = language;
      if (email != null && email.isNotEmpty) {
        _email.text = email;
        _remember = true;
      }
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _api.close();
    super.dispose();
  }

  Future<void> _changeLanguage(String language) async {
    setState(() {
      _language = language;
      _formError = null;
      _emailError = null;
      _passwordError = null;
    });
    await _store.saveLanguage(language);
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    final email = _email.text.trim();
    final password = _password.text;

    String? emailError;
    String? passwordError;

    if (email.isEmpty) {
      emailError = _t.get('emailRequired');
    } else if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      emailError = _t.get('emailInvalid');
    }
    if (password.isEmpty) passwordError = _t.get('passwordRequired');

    if (emailError != null || passwordError != null) {
      setState(() {
        _emailError = emailError;
        _passwordError = passwordError;
        _formError = null;
      });
      return;
    }

    setState(() {
      _busy = true;
      _formError = null;
      _emailError = null;
      _passwordError = null;
    });

    try {
      final data = await _api.post(
        '/api/auth/login',
        body: <String, dynamic>{'email': email, 'password': password},
      );

      final token = '${data['token'] ?? ''}';
      final userJson = (data['user'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
      final user = TenantUser.fromJson(userJson);

      await _store.saveSession(token, user);
      unawaited(registerPushToken());
      await _store.saveRememberedEmail(_remember ? email : null);

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => switch (user.role) {
            'caretaker' => const StaffScreen(),
            'owner' => const AdminShell(),
            _ => TenantShell(language: _language),
          },
        ),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _emailError = error.fieldErrors['email'];
        _passwordError = error.fieldErrors['password'];
        if (_emailError == null && _passwordError == null) {
          _formError = error.message;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: LanguageSwitch(language: _language, onChanged: _changeLanguage),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 430),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Center(child: AppLogo(size: 104)),
                          const SizedBox(height: 16),
                          Text(
                            _t.get('appName'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontFamilyFallback: <String>['serif'],
                              color: Color(0xFFE9C767),
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _t.get('tagline'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10.5,
                              letterSpacing: 2.5,
                              color: Color(0xFFB9C6E0),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _card(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  _t.get('footer'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, letterSpacing: 1, color: Color(0xFF7D8DB1)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF14203C).withValues(alpha: 0.13),
            blurRadius: 34,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _label(_t.get('email')),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const <String>[AutofillHints.username],
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_emailError != null) setState(() => _emailError = null);
            },
            decoration: InputDecoration(
              hintText: _t.get('emailHint'),
              prefixIcon: const Icon(Icons.mail_outline_rounded, size: 20),
              errorText: _emailError,
            ),
          ),
          const SizedBox(height: 14),
          _label(_t.get('password')),
          TextField(
            controller: _password,
            obscureText: _obscure,
            autofillHints: const <String>[AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _busy ? null : _submit(),
            onChanged: (_) {
              if (_passwordError != null) setState(() => _passwordError = null);
            },
            decoration: InputDecoration(
              hintText: '••••••••',
              prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
              errorText: _passwordError,
              suffixIcon: IconButton(
                tooltip: _obscure ? _t.get('showPassword') : _t.get('hidePassword'),
                icon: Icon(
                  _obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  size: 20,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: <Widget>[
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _remember = !_remember),
                  borderRadius: BorderRadius.circular(8),
                  child: Row(
                    children: <Widget>[
                      Checkbox(
                        value: _remember,
                        onChanged: (value) => setState(() => _remember = value ?? false),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      Flexible(
                        child: Text(
                          _t.get('remember'),
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF44506B)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _formError = _t.get('forgotMessage')),
                child: Text(
                  _t.get('forgot'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2F62D6),
                  ),
                ),
              ),
            ],
          ),
          if (_formError != null) ...<Widget>[
            const SizedBox(height: 4),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.roseBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _formError!,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.45,
                  color: AppColors.roseInk,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
          PrimaryButton(
            label: _t.get('login'),
            busyLabel: _t.get('loggingIn'),
            busy: _busy,
            onPressed: _submit,
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              _t.get('noLogin'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, height: 1.5, color: AppColors.muted),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const RegisterScreen()),
              ),
              child: const Text(
                'New flat member? Create an account',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: Color(0xFF44506B),
          ),
        ),
      );

}
