import 'package:flutter/foundation.dart';

/// Lightweight logging wrapper.
///
/// - No-ops in release/profile builds so nothing leaks to production logs.
/// - Never log request/response bodies, tokens, or credentials - message +
///   status code only.
class AppLog {
  AppLog._();

  static void d(String message) {
    if (kDebugMode) debugPrint('[debug] $message');
  }

  static void w(String message) {
    if (kDebugMode) debugPrint('[warn]  $message');
  }

  static void e(String message, [Object? error]) {
    if (kDebugMode) {
      debugPrint('[error] $message${error != null ? ' | $error' : ''}');
    }
  }
}
