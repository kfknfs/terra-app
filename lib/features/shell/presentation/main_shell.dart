import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../about/presentation/about_screen.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../notifications/domain/status_alert_tracker.dart';
import '../../notifications/presentation/status_alarm_dialog.dart';
import '../../notifications/providers/notification_providers.dart';
import 'widgets/terra_bottom_nav.dart';

/// Kerangka navigasi utama setelah pengguna masuk.
///
/// [IndexedStack] menjaga Dashboard dan pemantauan notifikasi tetap hidup saat
/// berpindah tab, sehingga timer kesegaran data, grafik tren, dan peringatan
/// status tetap aktif lintas tab.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;
  bool _alarmDialogOpen = false;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    ref.watch(statusAlertCoordinatorProvider);

    ref.listen<StatusAlertNotification?>(activeAlarmAlertProvider, (_, next) {
      if (next == null) {
        return;
      }

      unawaited(_triggerHapticSafely(next.currentStatus));

      if (!_alarmDialogOpen && mounted) {
        _alarmDialogOpen = true;
        unawaited(_showAlarmDialog());
      }
    });

    return Scaffold(
      backgroundColor: palette.background,
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(user: widget.user),
          HistoryScreen(user: widget.user),
          AboutScreen(user: widget.user),
        ],
      ),
      bottomNavigationBar: TerraBottomNavigationBar(
        index: _index,
        onChanged: (index) {
          if (index != _index) {
            setState(() => _index = index);
          }
        },
      ),
    );
  }

  Future<void> _showAlarmDialog() async {
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.72),
        builder: (_) => StatusAlarmDialog(
          isOnDashboard: _index == 0,
          onOpenDashboard: () {
            if (mounted && _index != 0) {
              setState(() => _index = 0);
            }
          },
        ),
      );
    } finally {
      _alarmDialogOpen = false;
      if (mounted && ref.read(activeAlarmAlertProvider) != null) {
        ref.read(activeAlarmAlertProvider.notifier).dismiss();
      }
    }
  }

  Future<void> _triggerHapticSafely(TerraStatus status) async {
    try {
      await ref.read(alarmHapticProvider)(status);
    } on Object catch (error) {
      debugPrint('TERRA: error memicu getaran alarm: $error');
    }
  }
}
