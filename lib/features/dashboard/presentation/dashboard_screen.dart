import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/terra_palette.dart';
import '../../auth/domain/app_user.dart';
import '../domain/dashboard_view_state.dart';
import '../providers/dashboard_providers.dart';
import 'dashboard_style.dart';
import 'widgets/dashboard_air_card.dart';
import 'widgets/dashboard_connection_card.dart';
import 'widgets/dashboard_debug_panel.dart';
import 'widgets/dashboard_footer_info.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_hero.dart';
import 'widgets/dashboard_metric_grid.dart';
import 'widgets/dashboard_moisture_card.dart';
import 'widgets/dashboard_status_meaning_card.dart';
import 'widgets/dashboard_tilt_card.dart';
import 'widgets/dashboard_trend_card.dart';
import 'widgets/dashboard_vibration_card.dart';

/// Layar Dashboard lengkap dengan enam kondisi tampilan.
///
/// Susunan bagian mengikuti varian desain per kondisi: data usang dan
/// koneksi terputus menyembunyikan Sensor Getaran serta Arti Status, sedangkan
/// menunggu data mengganti detail sensor dengan Status Koneksi.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.user, this.onOpenAbout});

  final AppUser user;
  final VoidCallback? onOpenAbout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardViewModelProvider);
    final palette = TerraPalette.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: dashboardPageGradient(palette, state.condition),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            DashboardHeader(
              user: user,
              condition: state.condition,
              onAvatarTap: onOpenAbout,
            ),
            const SizedBox(height: 16),
            DashboardHero(
              state: state,
              onRetry: () =>
                  ref.read(dashboardViewModelProvider.notifier).retry(),
            ),
            const SizedBox(height: 12),
            DashboardMetricGrid(state: state),
            const SizedBox(height: 12),
            DashboardTrendCard(state: state),
            ..._conditionSections(state),
            const SizedBox(height: 12),
            DashboardFooterInfo(state: state),
            if (kDebugMode && AppConfig.useMock) ...[
              const SizedBox(height: 12),
              const DashboardDebugPanel(),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _conditionSections(DashboardViewState state) {
    final condition = state.condition;

    if (condition.isLive) {
      return [
        const SizedBox(height: 12),
        DashboardTiltCard(state: state),
        const SizedBox(height: 12),
        DashboardVibrationCard(state: state),
        const SizedBox(height: 12),
        DashboardMoistureCard(state: state),
        const SizedBox(height: 12),
        DashboardAirCard(state: state),
        const SizedBox(height: 12),
        DashboardStatusMeaningCard(activeStatus: condition.status),
      ];
    }

    if (condition.isWaiting) {
      return [
        const SizedBox(height: 12),
        const DashboardConnectionCard(),
        const SizedBox(height: 12),
        const DashboardStatusMeaningCard(activeStatus: null),
      ];
    }

    // Data usang dan koneksi terputus: detail sensor tanpa getaran dan tanpa
    // Arti Status, karena status lama tidak boleh dianggap kondisi saat ini.
    return [
      const SizedBox(height: 12),
      DashboardTiltCard(state: state),
      const SizedBox(height: 12),
      DashboardMoistureCard(state: state),
      const SizedBox(height: 12),
      DashboardAirCard(state: state),
    ];
  }
}
