import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api/api_client.dart';
import 'app.dart';
import 'config.dart';
import 'services/screen_time.dart';
import 'state/account_store.dart';
import 'state/focus_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final api = ApiClient(baseUrl: AppConfig.apiBaseUrl);
  final account = AccountStore(api, prefs);
  final focus = FocusController(api: api, account: account, screenTime: ScreenTimeService());
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: account),
        ChangeNotifierProvider.value(value: focus),
      ],
      child: const FocusApp(),
    ),
  );
  await account.restore();
}
