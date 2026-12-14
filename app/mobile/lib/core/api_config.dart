import 'package:flutter/foundation.dart';

/// Where the backend lives.
///
/// Change it at run time:
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.5:4000
///
/// Defaults:
/// - Web and Windows: 127.0.0.1
/// - Android emulator: 10.0.2.2 (the emulator's name for your computer)
/// - Real phone: pass API_BASE_URL with your computer's LAN address.
class ApiConfig {
  static const int port = 4000;

  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://127.0.0.1:$port';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:$port';
    }
    return 'http://127.0.0.1:$port';
  }
}
