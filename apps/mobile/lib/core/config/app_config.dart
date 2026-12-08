import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Static configuration resolved at build time via `--dart-define`.
class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  final String apiBaseUrl;

  static const _definedBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Terms version the user accepts on registration.
  static const acceptedTermsVersion = '2026-12-draft';

  /// Fallback IANA timezone when the platform cannot provide one.
  static const fallbackTimezone = 'America/Argentina/Buenos_Aires';

  factory AppConfig.fromEnvironment() {
    if (_definedBaseUrl.isNotEmpty) {
      return const AppConfig(apiBaseUrl: _definedBaseUrl);
    }
    return AppConfig(apiBaseUrl: defaultBaseUrl());
  }

  /// Android emulators reach the host machine through 10.0.2.2.
  static String defaultBaseUrl() {
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:3000';
    return 'http://localhost:3000';
  }
}
