import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../form_ui.dart';
import '../navigation.dart';
import '../store.dart';
import '../theme.dart';
import '../ui.dart';
import '../validation.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.signup});
  final bool signup;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  final TextEditingController _repeat = TextEditingController();
  bool _attempted = false;
  bool _busy = false;
  Map<String, String> _serverErrors = {};
  String _formError = '';

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  List<FieldSpec> get _fields => widget.signup ? signUpFields : loginFields;

  Map<String, String> _values() => {
    'name': _name.text,
    'email': _email.text,
    'password': _password.text,
    'repeat': _repeat.text,
  };

  Map<String, String> _computeErrors() {
    if (!_attempted && _serverErrors.isEmpty) return {};
    final values = _values();
    final extra =
        widget.signup &&
            values['repeat']!.isNotEmpty &&
            values['password'] != values['repeat']
        ? <String, String>{
            'repeat': 'Passwords do not match. Re-enter the same password.',
          }
        : <String, String>{};
    return validateFields(
      values: values,
      fields: _fields,
      extra: extra,
      serverErrors: _serverErrors,
    );
  }

  void _onChanged(String id) {
    _serverErrors.remove(id);
    if (id == 'email' || id == 'password') {
      _serverErrors.remove('email');
      _serverErrors.remove('password');
    }
    _formError = '';
    setState(() {});
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _attempted = true;
      _serverErrors = {};
      _formError = '';
    });
    if (_computeErrors().isNotEmpty) return;
    setState(() => _busy = true);
    final store = AppScope.read(context);
    final email = _email.text.trim().toLowerCase();
    final password = _password.text;
    final result = widget.signup
        ? await store.signUp(
            name: _name.text.trim(),
            email: email,
            password: password,
          )
        : await store.signIn(email: email, password: password);
    if (!mounted) return;
    if (!result.ok) {
      setState(() {
        _busy = false;
        _serverErrors = Map<String, String>.from(result.fieldErrors);
        _formError = result.formError ?? '';
        _attempted = true;
      });
      return;
    }
    store.setFlash(
      widget.signup
          ? 'Account created successfully.'
          : 'Logged in successfully.',
    );
    Navigator.of(context).pushNamedAndRemoveUntil('/profile', (route) => false);
  }

  Widget _textField({
    required String id,
    required TextEditingController controller,
    required String label,
    bool required = false,
    bool obscure = false,
    bool email = false,
    int? maxLength,
    String? error,
    TextInputAction textInputAction = TextInputAction.next,
  }) {
    final c = context.cm;
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cmFieldLabel(context, label, required: required),
          TextField(
            controller: controller,
            obscureText: obscure,
            enableSuggestions: !obscure,
            autocorrect: !obscure && !email,
            keyboardType: email
                ? TextInputType.emailAddress
                : TextInputType.text,
            textInputAction: textInputAction,
            maxLength: maxLength,
            onChanged: (_) => _onChanged(id),
            onSubmitted: (_) => _submit(),
            style: cmText(c),
            decoration: cmInputDecoration(
              c,
              errorText: error,
            ).copyWith(counterText: ''),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.cm;
    final w = MediaQuery.sizeOf(context).width;
    final signup = widget.signup;
    final errors = _computeErrors();
    final fields = <Widget>[
      if (signup)
        _textField(
          id: 'name',
          controller: _name,
          label: 'Full name',
          required: true,
          maxLength: 80,
          error: errors['name'],
        ),
      _textField(
        id: 'email',
        controller: _email,
        label: 'Email address',
        required: true,
        email: true,
        error: errors['email'],
      ),
      _textField(
        id: 'password',
        controller: _password,
        label: 'Demo password (at least 6 characters)',
        required: true,
        obscure: true,
        error: errors['password'],
      ),
      if (signup)
        _textField(
          id: 'repeat',
          controller: _repeat,
          label: 'Confirm password',
          required: true,
          obscure: true,
          error: errors['repeat'],
          textInputAction: TextInputAction.done,
        ),
    ];
    return SiteScaffold(
      pageKey: signup ? 'signup' : 'login',
      showBottomNav: false,
      child: CmMain(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PageHeading(
                  title: signup ? 'Create your account' : 'Welcome back',
                  desc: signup
                      ? 'Start planning delicious meals.'
                      : 'Log in to your local CookMate profile.',
                ),
                CmCard(
                  padding: EdgeInsets.all(isPhone(w) ? 17 : 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const CmRequiredNote(),
                      CmValidationSummary(errors: errors, fields: _fields),
                      ...fields,
                      Text(
                        'Local demonstration only. Do not use a real password.',
                        style: cmText(c, color: c.muted),
                      ),
                      if (_formError.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 18),
                          child: Text(
                            _formError,
                            style: cmText(
                              c,
                              size: 14,
                              weight: FontWeight.w600,
                              color: c.danger,
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: CmButton(
                          label: signup ? 'Sign up' : 'Login',
                          onPressed: _busy ? null : _submit,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 48),
                        child: Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              signup ? 'Already registered? ' : 'New here? ',
                              style: cmText(c),
                            ),
                            CmLink(
                              signup ? 'Login' : 'Create an account',
                              minHeight: 44,
                              onTap: () =>
                                  Navigator.of(context).pushReplacementNamed(
                                    signup ? '/login' : '/signup',
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
