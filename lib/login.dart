import 'package:flutter/material.dart';
import 'api.dart';
import 'models.dart';
import 'ui.dart';

class LoginScreen extends StatefulWidget {
  final void Function(AppUser) onLogin;
  const LoginScreen({super.key, required this.onLogin});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _user = TextEditingController();
  final _pass = TextEditingController();
  String _error = '';
  bool _busy = false;

  Future<void> _submit() async {
    if (_user.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _error = 'Enter your username and password.');
      return;
    }
    setState(() { _busy = true; _error = ''; });
    try {
      final u = await Api.instance.login(_user.text.trim(), _pass.text);
      widget.onLogin(u);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('▌▍▌▌▍', style: TextStyle(fontSize: 32, letterSpacing: 2, color: kLeaf)),
                  const SizedBox(height: 8),
                  const Text('PFT-CMS', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text('Sign in to request files, review requests, or show your pickup barcode.', style: TextStyle(color: kMuted)),
                  const SizedBox(height: 20),
                  const Text('Username', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _user, autocorrect: false, enableSuggestions: false,
                      textInputAction: TextInputAction.next, autofillHints: const [AutofillHints.username]),
                  const SizedBox(height: 14),
                  const Text('Password', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  TextField(controller: _pass, obscureText: true, onSubmitted: (_) => _submit(),
                      autofillHints: const [AutofillHints.password]),
                  if (_error.isNotEmpty) errorText(_error),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _busy ? null : _submit, child: Text(_busy ? 'Signing in…' : 'Sign in')),
                ]),
              ),
            ),
          ),
        ),
      );
}
