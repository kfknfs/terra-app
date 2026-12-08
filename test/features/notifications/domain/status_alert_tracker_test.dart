import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/dashboard_view_state.dart';
import 'package:terra/features/dashboard/domain/realtime_telemetry.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/notifications/domain/status_alert_tracker.dart';

import '../../../support/dashboard_fixtures.dart';

DashboardViewState _liveState(TerraStatus status, {RealtimeTelemetry? reading}) {
  final condition = switch (status) {
    TerraStatus.aman => DashboardCondition.aman,
    TerraStatus.waspada => DashboardCondition.waspada,
    TerraStatus.bahaya => DashboardCondition.bahaya,
  };
  return DashboardViewState(
    condition: condition,
    serverNow: dashboardTestNow,
    telemetry: reading ?? telemetryFor(status),
  );
}

DashboardViewState _nonLiveState(
  DashboardCondition condition, {
  TerraStatus? lastStatus,
}) {
  return DashboardViewState(
    condition: condition,
    serverNow: dashboardTestNow,
    telemetry: lastStatus != null ? telemetryFor(lastStatus) : null,
    connected: condition != DashboardCondition.koneksiTerputus,
  );
}

void main() {
  test('pembacaan live pertama tidak memicu notifikasi apa pun', () {
    for (final initialStatus in TerraStatus.values) {
      final tracker = StatusAlertTracker();
      final alert = tracker.evaluate(_liveState(initialStatus));
      expect(
        alert,
        isNull,
        reason: 'Status awal ${initialStatus.label} tidak boleh memicu notif',
      );
      expect(tracker.lastLiveStatus, initialStatus);
    }
  });

  test('transisi menungguData ke live pertama BAHAYA tidak memicu notifikasi', () {
    final tracker = StatusAlertTracker();

    expect(
      tracker.evaluate(_nonLiveState(DashboardCondition.menungguData)),
      isNull,
    );
    expect(tracker.evaluate(_liveState(TerraStatus.bahaya)), isNull);
    expect(tracker.lastLiveStatus, TerraStatus.bahaya);
  });

  test('perubahan AMAN ke WASPADA memicu notifikasi dengan detail sensor', () {
    final tracker = StatusAlertTracker();

    expect(tracker.evaluate(_liveState(TerraStatus.aman)), isNull);
    final alert = tracker.evaluate(_liveState(TerraStatus.waspada));

    expect(alert, isNotNull);
    expect(alert!.id, StatusAlertNotification.waspadaNotificationId);
    expect(alert.previousStatus, TerraStatus.aman);
    expect(alert.currentStatus, TerraStatus.waspada);
    expect(alert.title, contains('WASPADA'));
    expect(alert.body, contains('AMAN'));
    expect(alert.body, contains('21,7°'));
    expect(alert.body, contains('62,5%'));
    expect(alert.payload, 'status:WASPADA');
    expect(alert.effectiveTiltText, '21,7°');
    expect(alert.moistureText, '62,5%');
    expect(alert.vibrationText, '0,18 g');
    expect(alert.ledLabel, 'LED Kuning');
    expect(alert.buzzerLabel, 'Buzzer: Beep 1x/detik');
    expect(alert.triggeredAt, dashboardTestNow);
  });

  test('pembacaan WASPADA berulang tidak menduplikasi notifikasi', () {
    final tracker = StatusAlertTracker();

    tracker.evaluate(_liveState(TerraStatus.aman));
    expect(tracker.evaluate(_liveState(TerraStatus.waspada)), isNotNull);
    expect(tracker.evaluate(_liveState(TerraStatus.waspada)), isNull);
    expect(tracker.evaluate(_liveState(TerraStatus.waspada)), isNull);
  });

  test('perubahan WASPADA ke BAHAYA memicu notifikasi BAHAYA', () {
    final tracker = StatusAlertTracker();

    tracker.evaluate(_liveState(TerraStatus.waspada));
    final alert = tracker.evaluate(_liveState(TerraStatus.bahaya));

    expect(alert, isNotNull);
    expect(alert!.id, StatusAlertNotification.bahayaNotificationId);
    expect(alert.previousStatus, TerraStatus.waspada);
    expect(alert.currentStatus, TerraStatus.bahaya);
    expect(alert.title, contains('BAHAYA'));
    expect(alert.body, contains('WASPADA'));
    expect(alert.body, contains('34,8°'));
    expect(alert.body, contains('83,1%'));
    expect(alert.payload, 'status:BAHAYA');
    expect(alert.effectiveTiltText, '34,8°');
    expect(alert.moistureText, '83,1%');
    expect(alert.vibrationText, '0,46 g');
    expect(alert.ledLabel, 'LED Merah');
    expect(alert.buzzerLabel, 'Buzzer: Kontinu');
    expect(alert.triggeredAt, dashboardTestNow);
  });

  test('perubahan BAHAYA ke AMAN tidak memicu notifikasi, lalu AMAN ke WASPADA memicu lagi', () {
    final tracker = StatusAlertTracker();

    tracker.evaluate(_liveState(TerraStatus.waspada));
    expect(tracker.evaluate(_liveState(TerraStatus.bahaya)), isNotNull);
    expect(tracker.evaluate(_liveState(TerraStatus.aman)), isNull);

    final nextAlert = tracker.evaluate(_liveState(TerraStatus.waspada));
    expect(nextAlert, isNotNull);
    expect(nextAlert!.previousStatus, TerraStatus.aman);
    expect(nextAlert.currentStatus, TerraStatus.waspada);
  });

  test('perubahan BAHAYA ke WASPADA memicu notifikasi WASPADA', () {
    final tracker = StatusAlertTracker();

    tracker.evaluate(_liveState(TerraStatus.bahaya));
    final alert = tracker.evaluate(_liveState(TerraStatus.waspada));

    expect(alert, isNotNull);
    expect(alert!.previousStatus, TerraStatus.bahaya);
    expect(alert.currentStatus, TerraStatus.waspada);
  });

  test('kondisi dataUsang dan koneksiTerputus tidak memicu notifikasi maupun mereset status terakhir', () {
    final tracker = StatusAlertTracker();

    tracker.evaluate(_liveState(TerraStatus.waspada));
    expect(
      tracker.evaluate(
        _nonLiveState(DashboardCondition.dataUsang, lastStatus: TerraStatus.waspada),
      ),
      isNull,
    );
    expect(
      tracker.evaluate(
        _nonLiveState(
          DashboardCondition.koneksiTerputus,
          lastStatus: TerraStatus.waspada,
        ),
      ),
      isNull,
    );
    expect(tracker.evaluate(_liveState(TerraStatus.waspada)), isNull);

    final resetTracker = StatusAlertTracker();
    resetTracker.evaluate(_liveState(TerraStatus.aman));
    expect(
      resetTracker.evaluate(
        _nonLiveState(DashboardCondition.dataUsang, lastStatus: TerraStatus.aman),
      ),
      isNull,
    );
    final dangerAlert = resetTracker.evaluate(_liveState(TerraStatus.bahaya));
    expect(dangerAlert, isNotNull);
    expect(dangerAlert!.previousStatus, TerraStatus.aman);
    expect(dangerAlert.currentStatus, TerraStatus.bahaya);
  });

  test('nilai sensor null tetap diformat aman dengan tanda strip', () {
    final tracker = StatusAlertTracker();

    tracker.evaluate(_liveState(TerraStatus.aman));
    final alert = tracker.evaluate(
      _liveState(
        TerraStatus.bahaya,
        reading: RealtimeTelemetry(
          status: TerraStatus.bahaya,
          timestamp: dashboardTestNow.millisecondsSinceEpoch,
        ),
      ),
    );

    expect(alert, isNotNull);
    expect(alert!.body, contains('kemiringan -'));
    expect(alert.body, contains('kelembapan -'));
    expect(alert.effectiveTiltText, '-');
    expect(alert.moistureText, '-');
    expect(alert.vibrationText, '-');
    expect(alert.ledLabel, isNull);
    expect(alert.buzzerLabel, isNull);
    expect(alert.triggeredAt, dashboardTestNow);
  });

  test('reset mengosongkan status terakhir sehingga pembacaan berikutnya diperlakukan sebagai awal', () {
    final tracker = StatusAlertTracker();

    tracker.evaluate(_liveState(TerraStatus.aman));
    expect(tracker.lastLiveStatus, TerraStatus.aman);

    tracker.reset();
    expect(tracker.lastLiveStatus, isNull);
    expect(tracker.evaluate(_liveState(TerraStatus.bahaya)), isNull);
    expect(tracker.lastLiveStatus, TerraStatus.bahaya);
  });

  test('evaluateDetailed memunculkan popupAlert saat cold-start WASPADA/BAHAYA tanpa mengirim notifikasi OS', () {
    final amanTracker = StatusAlertTracker();
    final amanEval = amanTracker.evaluateDetailed(_liveState(TerraStatus.aman));
    expect(amanEval.systemNotification, isNull);
    expect(amanEval.popupAlert, isNull);

    final waspadaTracker = StatusAlertTracker();
    final waspadaEval = waspadaTracker.evaluateDetailed(
      _liveState(TerraStatus.waspada),
    );
    expect(waspadaEval.systemNotification, isNull);
    expect(waspadaEval.popupAlert, isNotNull);
    expect(waspadaEval.popupAlert!.previousStatus, isNull);
    expect(waspadaEval.popupAlert!.currentStatus, TerraStatus.waspada);
    expect(waspadaEval.popupAlert!.ledState, TerraLed.kuning);
    expect(waspadaEval.popupAlert!.buzzerActive, isTrue);

    final repeatedEval = waspadaTracker.evaluateDetailed(
      _liveState(TerraStatus.waspada),
    );
    expect(repeatedEval.systemNotification, isNull);
    expect(repeatedEval.popupAlert, isNull);

    final staleTracker = StatusAlertTracker();
    final staleEval = staleTracker.evaluateDetailed(
      _nonLiveState(DashboardCondition.dataUsang, lastStatus: TerraStatus.bahaya),
    );
    expect(staleEval.systemNotification, isNull);
    expect(staleEval.popupAlert, isNull);

    final liveAfterStale = staleTracker.evaluateDetailed(
      _liveState(TerraStatus.bahaya),
    );
    expect(liveAfterStale.systemNotification, isNull);
    expect(liveAfterStale.popupAlert, isNotNull);
    expect(liveAfterStale.popupAlert!.previousStatus, isNull);
    expect(liveAfterStale.popupAlert!.currentStatus, TerraStatus.bahaya);
    expect(liveAfterStale.popupAlert!.ledState, TerraLed.merah);
    expect(liveAfterStale.popupAlert!.buzzerActive, isTrue);
  });

  test('fromNativeEmergencyPayload mem-parsing payload BAHAYA/WASPADA dan menolak AMAN/FAULT', () {
    final bahaya = StatusAlertNotification.fromNativeEmergencyPayload(<Object?, Object?>{
      'status': 'BAHAYA',
      'previous_status': 'WASPADA',
      'roll': 16.4,
      'pitch': -5.2,
      'moisture': 78.5,
      'vibration_delta': 0.35,
      'led_red': 1,
      'buzzer_active': 1,
      'triggered_at_ms': dashboardTestNow.millisecondsSinceEpoch,
    });
    expect(bahaya, isNotNull);
    expect(bahaya!.currentStatus, TerraStatus.bahaya);
    expect(bahaya.previousStatus, TerraStatus.waspada);
    expect(bahaya.effectiveTiltText, '16,4°');
    expect(bahaya.moistureText, '78,5%');
    expect(bahaya.vibrationText, '0,35 g');
    expect(bahaya.ledState, TerraLed.merah);
    expect(bahaya.buzzerActive, isTrue);

    final minimalWaspada = StatusAlertNotification.fromNativeEmergencyPayload(<Object?, Object?>{
      'status': 'waspada',
    });
    expect(minimalWaspada, isNotNull);
    expect(minimalWaspada!.currentStatus, TerraStatus.waspada);
    expect(minimalWaspada.effectiveTiltText, '-');
    expect(minimalWaspada.moistureText, '-');

    expect(
      StatusAlertNotification.fromNativeEmergencyPayload(<Object?, Object?>{'status': 'AMAN'}),
      isNull,
    );
    expect(
      StatusAlertNotification.fromNativeEmergencyPayload(<Object?, Object?>{'status': 'FAULT'}),
      isNull,
    );
    expect(
      StatusAlertNotification.fromNativeEmergencyPayload(<Object?, Object?>{}),
      isNull,
    );
  });
}
