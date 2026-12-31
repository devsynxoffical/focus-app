import 'dart:io' show Platform;

import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

import '../../config.dart';
import '../../state/account_store.dart';
import '../theme.dart';
import 'email_auth_screen.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, this.showApple});

  /// Overrides the platform check (for tests).
  final bool? showApple;

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static bool _googleReady = false;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _apple() => _run(() async {
        try {
          final cred = await SignInWithApple.getAppleIDCredential(
            scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName],
          );
          final token = cred.identityToken;
          if (token == null) throw Exception('Apple sign-in did not return a token');
          final name = [cred.givenName, cred.familyName].whereType<String>().join(' ').trim();
          if (!mounted) return;
          await context.read<AccountStore>().signInWithApple(token, name);
        } on SignInWithAppleAuthorizationException catch (e) {
          if (e.code == AuthorizationErrorCode.canceled) return;
          rethrow;
        }
      });

  Future<void> _google() => _run(() async {
        final google = GoogleSignIn.instance;
        if (!_googleReady) {
          await google.initialize(
            clientId: AppConfig.googleIosClientId.isEmpty ? null : AppConfig.googleIosClientId,
            serverClientId: AppConfig.googleServerClientId,
          );
          _googleReady = true;
        }
        try {
          final account = await google.authenticate();
          final idToken = account.authentication.idToken;
          if (idToken == null) throw Exception('Google sign-in did not return a token');
          if (!mounted) return;
          await context.read<AccountStore>().signInWithGoogle(idToken);
        } on GoogleSignInException catch (e) {
          if (e.code == GoogleSignInExceptionCode.canceled) return;
          rethrow;
        }
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showApple = widget.showApple ?? Platform.isIOS;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Icon(Icons.timer_outlined, size: 88, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(AppConfig.appName, textAlign: TextAlign.center, style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(
                'Focus for real, earn coins and grow your own realm.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge,
              ),
              const Spacer(),
              if (_busy) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator())),
              if (showApple) ...[
                FilledButton.icon(
                  onPressed: _busy ? null : _apple,
                  icon: const Icon(Icons.apple),
                  label: const Text('Continue with Apple'),
                  style: FilledButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
                ),
                const SizedBox(height: 12),
              ],
              if (AppConfig.googleSignInConfigured) ...[
                OutlinedButton.icon(onPressed: _busy ? null : _google, icon: const Icon(Icons.g_mobiledata, size: 32), label: const Text('Continue with Google')),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EmailAuthScreen())),
                icon: const Icon(Icons.mail_outline),
                label: const Text('Continue with email'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
