/// Application-wide configuration for Haco Voice Chat v2.0.
class AppConfig {
  static const String appName = 'Haco - แชตเสียงสด';
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
  static const String agoraAppId = String.fromEnvironment(
    'AGORA_APP_ID',
    defaultValue: 'YOUR_AGORA_APP_ID',
  );
  static const Duration freezeDuration = Duration(hours: 5);
  static const Duration socketReconnectDelay = Duration(seconds: 2);
  static const Duration socketReconnectDelayMax = Duration(seconds: 30);
  static const int socketReconnectAttempts = 15;
}
