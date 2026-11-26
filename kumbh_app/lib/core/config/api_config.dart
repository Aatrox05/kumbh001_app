import 'package:flutter/foundation.dart';

/// Centralized API Environment and Network Configuration
///
/// Ensures production builds never use localhost or emulator loopback addresses.
/// Provides environment-specific URL resolution and build-time flag overrides.
class ApiConfig {
  ApiConfig._();

  // Official production HTTPS backend endpoint
  static const String _prodBaseUrl =
      'https://api.kumbh2027.maharashtra.gov.in/api/v1';

  // Local development addresses
  static const String _localDevUrl = 'http://localhost:3000/api/v1';
  static const String _androidEmulatorUrl = 'http://10.0.2.2:3000/api/v1';
  static const String _localDevHttpsUrl = 'https://localhost:3443/api/v1';
  static const String _androidEmulatorHttpsUrl = 'https://10.0.2.2:3443/api/v1';

  /// Resolves the canonical base URL for API requests.
  ///
  /// Priority:
  /// 1. Compile-time environment override: `--dart-define=API_BASE_URL=https://...`
  ///    (Enforces HTTPS and rejects localhost/loopback in release mode).
  /// 2. Release Mode: Always uses secure production HTTPS endpoint.
  /// 3. Development Mode: Android emulator uses 10.0.2.2, Web/Desktop uses localhost.
  static String get baseUrl {
    // 1. Build-time override flag with release mode security validation
    const envUrl = String.fromEnvironment('API_BASE_URL');
    if (envUrl.isNotEmpty) {
      if (kReleaseMode) {
        if (!envUrl.startsWith('https://') ||
            envUrl.contains('localhost') ||
            envUrl.contains('127.0.0.1') ||
            envUrl.contains('10.0.2.2')) {
          throw StateError(
              'Security violation: Insecure or loopback API_BASE_URL is forbidden in release mode: $envUrl');
        }
      }
      return envUrl;
    }

    // 2. Production release mode guard: NEVER use localhost in production
    if (kReleaseMode) {
      return _prodBaseUrl;
    }

    // 3. Local HTTPS development flag (--dart-define=USE_HTTPS=true)
    const useDevHttps = bool.fromEnvironment('USE_HTTPS', defaultValue: false);
    if (useDevHttps) {
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        return _androidEmulatorHttpsUrl;
      }
      return _localDevHttpsUrl;
    }

    // 4. Android emulator loopback in development (HTTP)
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return _androidEmulatorUrl;
    }

    // 5. Desktop / Web / Local testing fallback
    return _localDevUrl;
  }
}
