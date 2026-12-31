/// Build-time configuration. Override with --dart-define, for example:
/// flutter build ipa --dart-define=API_BASE_URL=https://api.example.com
class AppConfig {
  /// Shown in the app. Change it here once the final name is chosen.
  static const appName = 'Study Savior';

  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api-production-cd0d3518.up.railway.app');

  /// Web OAuth client ID; Google ID tokens are issued for it.
  static const googleServerClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');

  /// iOS OAuth client ID (from the Google Cloud console).
  static const googleIosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  /// Public pages served by the API (also enter these in App Store Connect).
  static const termsUrl = '$apiBaseUrl/terms';
  static const privacyUrl = '$apiBaseUrl/privacy';

  static bool get googleSignInConfigured => googleServerClientId.isNotEmpty;
}
