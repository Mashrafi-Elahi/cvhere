import '../hosting/host_models.dart';

class AppConfig {
  const AppConfig({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.demoMode,
    required this.siteOrigin,
    required this.scannerApiUrl,
    required this.pythonScannerEnabled,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
      supabasePublishableKey: String.fromEnvironment(
        'SUPABASE_PUBLISHABLE_KEY',
      ),
      demoMode: bool.fromEnvironment('CVHERE_DEMO_MODE'),
      siteOrigin: String.fromEnvironment(
        'CVHERE_SITE_ORIGIN',
        defaultValue: 'https://cvhere.me',
      ),
      scannerApiUrl: String.fromEnvironment('SCANNER_API_URL'),
      pythonScannerEnabled: bool.fromEnvironment(
        'ENABLE_PYTHON_SCANNER',
      ),
    );
  }

  final String supabaseUrl;
  final String supabasePublishableKey;
  final bool demoMode;
  final String siteOrigin;
  final String scannerApiUrl;
  final bool pythonScannerEnabled;

  bool get hasSupabase =>
      Uri.tryParse(supabaseUrl)?.hasScheme == true &&
      supabasePublishableKey.trim().isNotEmpty;

  bool get accountServicesAvailable => hasSupabase || demoMode;

  String publicDocumentUrl(
    String username, {
    HostedDocumentKind kind = HostedDocumentKind.cv,
  }) {
    final String origin = siteOrigin.endsWith('/')
        ? siteOrigin.substring(0, siteOrigin.length - 1)
        : siteOrigin;
    return '$origin/${kind.routeSegment}/${username.toLowerCase()}';
  }

  String publicCvUrl(String username) => publicDocumentUrl(username);
}
