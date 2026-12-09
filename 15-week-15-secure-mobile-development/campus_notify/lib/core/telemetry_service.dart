import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Exception non-sensitif untuk simulasi laporan error non-fatal Crashlytics.
class BetaTelemetryCheckException implements Exception {
  final String message;

  const BetaTelemetryCheckException([
    this.message = 'Simulasi non-fatal error untuk verifikasi Crashlytics beta',
  ]);

  @override
  String toString() => 'BetaTelemetryCheckException: $message';
}

/// Service ringan untuk pencatatan Analytics dan Crashlytics secara aman di test maupun runtime.
class TelemetryService {
  final FirebaseAnalytics? _analytics;
  final FirebaseCrashlytics? _crashlytics;

  const TelemetryService({this._analytics, this._crashlytics});

  FirebaseAnalytics? get _resolvedAnalytics =>
      _analytics ??
      (Firebase.apps.isNotEmpty ? FirebaseAnalytics.instance : null);

  FirebaseCrashlytics? get _resolvedCrashlytics =>
      _crashlytics ??
      (Firebase.apps.isNotEmpty ? FirebaseCrashlytics.instance : null);

  /// Mengirim custom event `beta_feedback_sent` tanpa data pribadi/sensitif.
  Future<void> logBetaFeedback({String screenName = 'home_page'}) async {
    final analytics = _resolvedAnalytics;
    if (analytics == null) return;

    await analytics.logEvent(
      name: 'beta_feedback_sent',
      parameters: {'screen_name': screenName, 'release_track': 'beta'},
    );
  }

  /// Mencatat satu non-fatal error uji ke Firebase Crashlytics.
  Future<void> recordNonFatalCheck() async {
    final crashlytics = _resolvedCrashlytics;
    if (crashlytics == null) return;

    await crashlytics.recordError(
      const BetaTelemetryCheckException(),
      StackTrace.current,
      reason: 'beta_telemetry_manual_check',
      fatal: false,
    );
  }

  /// Memicu crash fatal secara eksplisit untuk verifikasi di perangkat uji.
  void triggerTestCrash() {
    final crashlytics = _resolvedCrashlytics;
    if (crashlytics == null) return;

    crashlytics.crash();
  }
}

/// Provider Riverpod untuk mengakses [TelemetryService].
final telemetryServiceProvider = Provider<TelemetryService>((ref) {
  return const TelemetryService();
});
