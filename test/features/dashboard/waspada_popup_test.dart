import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/notifications/domain/background_monitor_gateway.dart';
import 'package:terra/features/notifications/presentation/background_readiness_widgets.dart';
import 'package:terra/features/notifications/providers/notification_providers.dart';

class _RecordingBgGateway extends NoopBackgroundMonitorGateway {
  _RecordingBgGateway(BackgroundMonitorStatus status)
    : super(initialStatus: status);

  final List<(int, String)> scheduledTests = <(int, String)>[];

  @override
  Future<bool> scheduleTestOverlayAlarm({
    int delaySeconds = 5,
    String status = 'BAHAYA',
  }) async {
    scheduledTests.add((delaySeconds, status));
    return true;
  }
}

void main() {
  testWidgets(
    'BackgroundOverlayTestAction menjadwalkan uji WASPADA dan BAHAYA secara terpisah',
    (tester) async {
      final bgGateway = _RecordingBgGateway(
        const BackgroundMonitorStatus(
          isSupported: true,
          isRunning: true,
          monitorEnabled: true,
          notificationsEnabled: true,
          overlayEnabled: true,
          fullScreenIntentEnabled: true,
          ignoringBatteryOptimizations: true,
          androidSdkInt: 31,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            backgroundMonitorGatewayProvider.overrideWithValue(bgGateway),
          ],
          child: MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.all(16),
                child: BackgroundOverlayTestAction(
                  status: bgGateway.initialStatus,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Tes Pop-Up Latar (5 dtk)'), findsOneWidget);
      expect(find.text('Tes Pop-Up WASPADA (5 dtk)'), findsOneWidget);

      await tester.tap(find.text('Tes Pop-Up WASPADA (5 dtk)'));
      await tester.pump();
      expect(bgGateway.scheduledTests, const [(5, 'WASPADA')]);
      expect(find.textContaining('Uji WASPADA Aktif (5 dtk)'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      expect(find.text('Tes Pop-Up WASPADA (5 dtk)'), findsOneWidget);
    },
  );
}
