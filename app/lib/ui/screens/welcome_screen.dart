import 'dart:io' show Platform;

import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config.dart';
import '../../state/account_store.dart';
import '../theme.dart';
import '../widgets/royal.dart';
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
      final cred = await SignInWithApple.getAppleIDCredential(scopes: [AppleIDAuthorizationScopes.email]);
      final token = cred.identityToken;
      if (token == null) throw Exception('Apple sign-in did not return a token');
      if (!mounted) return;
      await context.read<AccountStore>().signInWithApple(token, cred.authorizationCode);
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
    final hero = (MediaQuery.sizeOf(context).height * 0.22).clamp(110.0, 200.0);
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/welcome_bg.jpg', fit: BoxFit.cover, alignment: const Alignment(0, 0.1), excludeFromSemantics: true),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Royal.night.withValues(alpha: 0.55),
                  Royal.night.withValues(alpha: 0.35),
                  Royal.night.withValues(alpha: 0.55),
                  Royal.night.withValues(alpha: 0.96),
                ],
                stops: const [0, 0.35, 0.62, 0.86],
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: IntrinsicHeight(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(28, 24, 28, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Spacer(flex: 1),
                          Center(
                            child: Glow(
                              size: hero * 1.2,
                              child: Animated.float(child: Art('island', size: hero)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            AppConfig.appName,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineLarge?.copyWith(
                              color: Royal.goldLight,
                              fontWeight: FontWeight.w800,
                              shadows: Royal.textShadow,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Center(child: OrnamentDivider()),
                          const SizedBox(height: 14),
                          Text(
                            'Master your time.\nBuild your kingdom.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: Royal.serif,
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                              color: Royal.parchment,
                              shadows: Royal.textShadow,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Every minute of focus earns gold for your realm.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(color: Royal.parchment, shadows: Royal.textShadow),
                          ),
                          const SizedBox(height: 22),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _Perk(art: 'coin', label: 'Earn gold'),
                              _Perk(art: 'cottage', label: 'Build'),
                              _Perk(art: 'chest_closed', label: 'Win chests'),
                            ],
                          ),
                          const Spacer(flex: 4),
                          if (_busy)
                            const Center(
                              child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()),
                            ),
                          if (showApple) ...[
                            FilledButton.icon(
                              onPressed: _busy ? null : _apple,
                              icon: const Icon(Icons.apple, size: 22),
                              label: const Text('Continue with Apple'),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          if (AppConfig.googleSignInConfigured) ...[
                            OutlinedButton.icon(
                              onPressed: _busy ? null : _google,
                              icon: const Icon(Icons.g_mobiledata, size: 32),
                              label: const Text('Continue with Google'),
                            ),
                            const SizedBox(height: 12),
                          ],
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EmailAuthScreen())),
                            icon: const Icon(Icons.mail_outline),
                            label: const Text('Continue with email'),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text('By continuing you agree to the ', style: theme.textTheme.bodySmall?.copyWith(color: Royal.muted)),
                              _Link('Terms', AppConfig.termsUrl),
                              Text(' and ', style: theme.textTheme.bodySmall?.copyWith(color: Royal.muted)),
                              _Link('Privacy Policy', AppConfig.privacyUrl),
                              Text('.', style: theme.textTheme.bodySmall?.copyWith(color: Royal.muted)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Perk extends StatelessWidget {
  const _Perk({required this.art, required this.label});
  final String art;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 64,
        height: 64,
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Royal.night.withValues(alpha: 0.6),
          border: Border.all(color: Royal.gold.withValues(alpha: 0.6)),
        ),
        child: Art(art, size: 48),
      ),
      const SizedBox(height: 6),
      Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: Royal.parchment, shadows: Royal.textShadow),
      ),
    ],
  );
}

class _Link extends StatelessWidget {
  const _Link(this.label, this.url);
  final String label;
  final String url;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    child: InkWell(
      onTap: () => launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Royal.goldLight,
            decoration: TextDecoration.underline,
            decorationColor: Royal.goldLight,
          ),
        ),
      ),
    ),
  );
}
