// ignore_for_file: prefer_void_to_null
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/notifications/data/flutter_local_notification_gateway.dart';
import 'package:terra/features/notifications/domain/status_alert_tracker.dart';

/// Plugin palsu yang hanya mencatat pemanggilan, tanpa menyentuh channel native.
class _RecordingPlugin implements FlutterLocalNotificationsPlugin {
  final List<Symbol> calls = <Symbol>[];
  NotificationDetails? lastDetails;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls.add(invocation.memberName);
    if (invocation.memberName == #show) {
      lastDetails =
          invocation.namedArguments[#notificationDetails]
              as NotificationDetails?;
    }
    if (invocation.memberName == #resolvePlatformSpecificImplementation) {
      return null;
    }
    return Future<Null>.value();
  }
}

const _alert = StatusAlertNotification(
  id: 1,
  previousStatus: TerraStatus.aman,
  currentStatus: TerraStatus.bahaya,
  title: 'TERRA · Status BAHAYA',
  body: 'Node-01 berubah dari AMAN ke BAHAYA.',
  payload: 'bahaya',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('tanpa guard, notifikasi BAHAYA mengirim fullScreenIntent dan pola getar darurat', () async {
    final plugin = _RecordingPlugin();
    final gateway = FlutterLocalNotificationGateway(plugin: plugin);

    await gateway.showStatusAlert(_alert);

    expect(plugin.calls, contains(#show));
    final android = plugin.lastDetails?.android;
    expect(android, isNotNull);
    expect(android!.fullScreenIntent, isTrue);
    expect(android.ongoing, isTrue);
    expect(android.autoCancel, isFalse);
    expect(
      android.vibrationPattern?.toList(),
      const [0, 400, 160, 400, 160, 500],
    );
  });

  test('guard shouldSuppressDisplay menahan notifikasi sebelum plugin', () async {
    final plugin = _RecordingPlugin();
    final gateway = FlutterLocalNotificationGateway(
      plugin: plugin,
      shouldSuppressDisplay: () => true,
    );

    await gateway.showStatusAlert(_alert);

    expect(plugin.calls, isEmpty);
  });

  test('pop-up in-app yang terlihat di depan menahan notifikasi tray', () async {
    final plugin = _RecordingPlugin();
    final gateway = FlutterLocalNotificationGateway(plugin: plugin)
      ..setInAppAlarmVisible(true);

    await gateway.showStatusAlert(_alert);

    expect(plugin.calls, isEmpty);
  });
}
