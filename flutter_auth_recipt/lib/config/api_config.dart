import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  // Change this based on your setup:
  // - Android Emulator: http://10.0.2.2:8000
  // - iOS Simulator: http://localhost:8000
  // - Physical Device (same Wi‑Fi): http://<YOUR_PC_IP>:8000
  // - Production: https://yourdomain.com

  // If you must hardcode, uncomment one of these:
  // static const String baseUrl = 'http://10.0.2.2:8000';
  // static const String baseUrl = 'http://192.168.1.8:8000';

  // Auto-detect sensible default at runtime.
  static String get baseUrl {
    if (kIsWeb) {
      // For Flutter web during local development
      return 'http://localhost:8000';
    }
    if (Platform.isAndroid) {
      // Android emulator cannot reach host with localhost; use 10.0.2.2
      return 'http://10.0.2.2:8000';
    }
    if (Platform.isIOS) {
      // iOS simulator can use localhost
      return 'http://localhost:8000';
    }
    // Fallback for physical devices; replace with your PC LAN IP if needed
    // Update this to match your PC's IP address (check with ipconfig on Windows)
    // Your current IP appears to be: 192.168.1.18 (from ipconfig output)
    return 'http://192.168.1.11:8000';
  }

  // Timeout settings
  // Increased connection timeout to handle slow server responses when busy
  static const Duration connectTimeout = Duration(minutes: 3); // Increased from 60s to 3min
  // Some phones/networks can be slow; allow more time for OCR/AI processing
  static const Duration receiveTimeout = Duration(minutes: 15); // Increased from 10min to 15min
  static const Duration sendTimeout = Duration(minutes: 10); // Increased from 5min to 10min
  
  // Image compression settings
  static const int imageQuality = 85;
  static const int minWidth = 1024;
  static const int minHeight = 1024;
}
