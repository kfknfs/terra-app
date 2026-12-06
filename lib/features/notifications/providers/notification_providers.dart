import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../dashboard/domain/dashboard_view_state.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../domain/local_notification_gateway.dart';
import '../domain/status_alert_tracker.dart';

/// Gateway notifikasi lokal aktif. Di-override pada `main.dart` atau test.
final localNotificationGatewayProvider = Provider<LocalNotificationGateway>(
  (ref) => const NoopLocalNotificationGateway(),
);

/// Mengamati perubahan status Dashboard dan memicu notifikasi lokal ketika
/// status berubah menjadi WASPADA atau BAHAYA selama proses aplikasi hidup.
final statusAlertCoordinatorProvider =
    Provider.autoDispose<StatusAlertTracker>((ref) {
      final gateway = ref.watch(localNotificationGatewayProvider);
      final tracker = StatusAlertTracker();

      unawaited(_requestPermissionSafely(gateway));

      // Jadikan pembacaan awal sebagai baseline agar pembukaan awal app tidak
      // pernah langsung memicu notifikasi.
      tracker.evaluate(ref.read(dashboardViewModelProvider));

      ref.listen<DashboardViewState>(dashboardViewModelProvider, (_, next) {
        final alert = tracker.evaluate(next);
        if (alert != null) {
          unawaited(_showAlertSafely(gateway, alert));
        }
      });

      ref.onDispose(tracker.reset);
      return tracker;
    });

Future<void> _requestPermissionSafely(LocalNotificationGateway gateway) async {
  try {
    await gateway.requestPermission();
  } on Object catch (error) {
    debugPrint('TERRA: error meminta izin notifikasi: $error');
  }
}

Future<void> _showAlertSafely(
  LocalNotificationGateway gateway,
  StatusAlertNotification alert,
) async {
  try {
    await gateway.showStatusAlert(alert);
  } on Object catch (error) {
    debugPrint('TERRA: error mengirim notifikasi status: $error');
  }
}
