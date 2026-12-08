/// Environment and API configuration for Monthly Cards.
///
/// Override at build/run time using `--dart-define=API_BASE_URL=...`.
class AppConfig {
  const AppConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _defaultBaseUrl =
      'https://monthlycardsnodebe-production.up.railway.app/api/v1';

  /// Base URL pointing to `monthlycards_node_backend` `/api/v1`.
  static String get apiBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl.replaceAll(RegExp(r'/+$'), '');
    }
    return _defaultBaseUrl;
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 25);
}
