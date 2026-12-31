import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../state/account_store.dart';
import '../theme.dart';
import '../widgets/royal.dart';

class EmailAuthScreen extends StatefulWidget {
  const EmailAuthScreen({super.key});

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final store = context.read<AccountStore>();
    try {
      if (_register) {
        await store.register(_email.text.trim(), _password.text, _name.text.trim());
      } else {
        await store.login(_email.text.trim(), _password.text);
      }
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_register ? 'Create account' : 'Sign in')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Center(child: Crest(size: 84)),
              const SizedBox(height: 12),
              Text(
                _register ? 'Found your kingdom' : 'Welcome back',
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: Royal.serif, fontSize: 24, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 24),
              if (_register) ...[
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name (shown on the leaderboard)'),
                  textInputAction: TextInputAction.next,
                  maxLength: 40,
                ),
                const SizedBox(height: 8),
              ],
              TextFormField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                textInputAction: TextInputAction.next,
                validator: (v) => (v == null || !v.contains('@')) ? 'Enter a valid email' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _password,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                validator: (v) => (_register && (v == null || v.length < 8)) ? 'At least 8 characters' : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_register ? 'Create account' : 'Sign in'),
              ),
              TextButton(
                onPressed: _busy ? null : () => setState(() => _register = !_register),
                child: Text(_register ? 'I already have an account' : 'New here? Create an account'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
