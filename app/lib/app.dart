import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'config.dart';
import 'state/account_store.dart';
import 'ui/home_shell.dart';
import 'ui/screens/welcome_screen.dart';
import 'ui/theme.dart';

class FocusApp extends StatelessWidget {
  const FocusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final status = context.select<AccountStore, AccountStatus>((a) => a.status);
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => RoyalBackdrop(child: child!),
      home: switch (status) {
        AccountStatus.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
        AccountStatus.signedOut => const WelcomeScreen(),
        AccountStatus.signedIn => const HomeShell(),
      },
    );
  }
}
