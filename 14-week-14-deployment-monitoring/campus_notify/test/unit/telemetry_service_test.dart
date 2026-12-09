import 'package:campus_notify/core/telemetry_service.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeFirebaseAnalytics extends Fake implements FirebaseAnalytics {
  String? lastEventName;
  Map<String, Object>? lastParameters;

  @override
  Future<void> logEvent({
    required String name,
    Map<String, Object>? parameters,
    List<AnalyticsEventItem>? items,
    AnalyticsCallOptions? callOptions,
  }) async {
    lastEventName = name;
    lastParameters = parameters;
  }
}

class _FakeFirebaseCrashlytics extends Fake implements FirebaseCrashlytics {
  Object? lastException;
  bool? lastFatal;
  dynamic lastReason;
  bool crashCalled = false;

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async {
    lastException = exception;
    lastReason = reason;
    lastFatal = fatal;
  }

  @override
  void crash() {
    crashCalled = true;
  }
}

void main() {
  group('TelemetryService Unit Tests', () {
    test(
      'Aman dipanggil tanpa exception saat Firebase belum diinisialisasi',
      () async {
        const service = TelemetryService();

        await expectLater(service.logBetaFeedback(), completes);
        await expectLater(service.recordNonFatalCheck(), completes);
        expect(() => service.triggerTestCrash(), returnsNormally);
      },
    );

    test(
      'telemetryServiceProvider dapat dibaca via ProviderContainer secara aman',
      () async {
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final service = container.read(telemetryServiceProvider);
        await expectLater(
          service.logBetaFeedback(screenName: 'notes_page'),
          completes,
        );
        await expectLater(service.recordNonFatalCheck(), completes);
      },
    );

    test('Meneruskan event Analytics, non-fatal error, dan crash ke instance Firebase', () async {
      final fakeAnalytics = _FakeFirebaseAnalytics();
      final fakeCrashlytics = _FakeFirebaseCrashlytics();
      final service = TelemetryService(
        analytics: fakeAnalytics,
        crashlytics: fakeCrashlytics,
      );

      await service.logBetaFeedback(screenName: 'home_page');
      expect(fakeAnalytics.lastEventName, 'beta_feedback_sent');
      expect(fakeAnalytics.lastParameters, {
        'screen_name': 'home_page',
        'release_track': 'beta',
      });

      await service.recordNonFatalCheck();
      expect(fakeCrashlytics.lastException, isA<BetaTelemetryCheckException>());
      expect(fakeCrashlytics.lastFatal, isFalse);
      expect(fakeCrashlytics.lastReason, 'beta_telemetry_manual_check');

      service.triggerTestCrash();
      expect(fakeCrashlytics.crashCalled, isTrue);
    });
  });
}
