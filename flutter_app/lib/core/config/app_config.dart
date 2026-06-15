class AppConfig {
  AppConfig._();

  // Values are injected at compile time via --dart-define=KEY=value.
  // Never read from a bundled asset file — that would expose secrets in the APK.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://taunya-bonier-amelie.ngrok-free.dev',
  );

  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: 'https://taunya-bonier-amelie.ngrok-free.dev',
  );

  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  static const String cloudflareTurnstileSiteKey = String.fromEnvironment(
    'CLOUDFLARE_TURNSTILE_SITE_KEY',
    defaultValue: '1x00000000000000000000AA',
  );
}
