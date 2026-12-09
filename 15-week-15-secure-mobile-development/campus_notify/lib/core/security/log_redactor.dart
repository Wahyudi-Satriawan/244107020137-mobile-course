import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

final RegExp _bearerPattern = RegExp(
  r'\bBearer\s+[^\s,;\]\}"\x27]+',
  caseSensitive: false,
);

final RegExp _googleApiKeyPattern = RegExp(r'AIza[0-9A-Za-z\-_]+');

final RegExp _queryKeyPattern = RegExp(
  r'\bkey=[^\s&\x27",;\]]+',
  caseSensitive: false,
);

final RegExp _jsonSensitiveFieldPattern = RegExp(
  r'"(password|passwd|pwd|access_token|refresh_token|id_token|fcm_token|token|api_key|apikey|secret)"\s*:\s*"[^"]*"',
  caseSensitive: false,
);

final RegExp _kvSensitiveFieldPattern = RegExp(
  r'\b(password|passwd|pwd|access_token|refresh_token|id_token|fcm_token|token|api_key|apikey|secret)\s*([:=])\s*[^\s,;\]\}"\x27]+',
  caseSensitive: false,
);

/// Menyamarkan kredensial, token, API key, dan pola sensitif lainnya dari string.
String redactSensitive(String input) {
  if (input.isEmpty) return input;

  var sanitized = input;
  sanitized = sanitized.replaceAll(_bearerPattern, 'Bearer [REDACTED]');
  sanitized = sanitized.replaceAll(_googleApiKeyPattern, 'AIza[REDACTED]');
  sanitized = sanitized.replaceAll(_queryKeyPattern, 'key=[REDACTED]');
  sanitized = sanitized.replaceAllMapped(
    _jsonSensitiveFieldPattern,
    (match) => '"${match.group(1)}": "[REDACTED]"',
  );
  sanitized = sanitized.replaceAllMapped(
    _kvSensitiveFieldPattern,
    (match) => '${match.group(1)}${match.group(2)}[REDACTED]',
  );
  return sanitized;
}

/// Mencatat log teredaksi hanya saat aplikasi berjalan dalam mode debug (`kDebugMode`).
void safeDebugLog(String message, {String name = 'CampusNotify'}) {
  if (!kDebugMode) return;
  developer.log(redactSensitive(message), name: name);
}
