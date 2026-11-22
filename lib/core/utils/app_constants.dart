import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Runtime configuration, read from .env. Point the app at a local server by
/// editing .env:
///   API_URL=http://10.0.2.2:5050
///   WS_URL=ws://10.0.2.2:5050
/// (10.0.2.2 is the host machine from the Android emulator.)
/// --dart-define still wins when set, for CI/build-time overrides.
class AppConstants {
  AppConstants._();

  static const String appName = 'Cloud Company';

  static const String _defaultApiUrl = 'https://api.cloudcompany.cc';
  static const String _defaultWsUrl = 'wss://api.cloudcompany.cc';

  static String get baseUrl =>
      const String.fromEnvironment('API_URL').isNotEmpty
      ? const String.fromEnvironment('API_URL')
      : (dotenv.env['API_URL']?.isNotEmpty == true
            ? dotenv.env['API_URL']!
            : _defaultApiUrl);

  static String get wsUrl => const String.fromEnvironment('WS_URL').isNotEmpty
      ? const String.fromEnvironment('WS_URL')
      : (dotenv.env['WS_URL']?.isNotEmpty == true
            ? dotenv.env['WS_URL']!
            : _defaultWsUrl);

  static const String siteUrl = 'https://cloudcompany.cc';
  static const String supportEmail = 'support@cloudcompany.cc';
  static const String whatsappNumber = '8801841911105';
}
