import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/terra_palette.dart';
import '../../ai_agent/domain/geo_actions.dart';
import '../../ai_agent/providers/geo_companion_providers.dart';
import '../../auth/domain/app_user.dart';
import '../providers/dashboard_providers.dart';
import '../providers/location_providers.dart';
import 'widgets/dashboard_connection_card.dart';
import 'widgets/dashboard_debug_panel.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_hero.dart';
import 'widgets/dashboard_location_card.dart';
import 'widgets/dashboard_metric_grid.dart';
import 'widgets/dashboard_trend_card.dart';

/// Layar Dashboard utama TERRA bebas duplikasi:
/// 1. Bar atas ramping (identitas node + kesegaran & latensi)
/// 2. Pelat Hero Klinometer Lereng (status solid + penampang real-time + LED/buzzer)
/// 3. Matriks Telemetri Hairline 2x2 + baris Udara DHT22 & Diagnostik 3D
/// 4. Grafik Seismograf 5 Menit berskala terpisah + touch-to-scrub
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key, required this.user, this.onOpenAbout});

  final AppUser user;
  final VoidCallback? onOpenAbout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(dashboardViewModelProvider);
    final showLocationCard = ref.watch(dashboardLocationCardVisibleProvider);
    final palette = TerraPalette.of(context);
    final anchors = ref.watch(geoSpotlightRegistryProvider);

    return ColoredBox(
      color: palette.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
          // Semua kartu tetap terbangun agar Geo bisa menggulir ke target.
          // ignore: deprecated_member_use
          cacheExtent: 3000,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            DashboardHeader(
              user: user,
              condition: state.condition,
              dataAge: state.dataAge,
              latency: state.latency,
              onAvatarTap: onOpenAbout,
            ),
            const SizedBox(height: 14),
            KeyedSubtree(
              key: anchors[GeoTargetId.dashboardClinometer],
              child: DashboardHero(
                state: state,
                onRetry: () =>
                    ref.read(dashboardViewModelProvider.notifier).retry(),
              ),
            ),
            const SizedBox(height: 12),
            KeyedSubtree(
              key: anchors[GeoTargetId.dashboardMetrics],
              child: DashboardMetricGrid(state: state),
            ),
            if (state.condition.isWaiting) ...[
              const SizedBox(height: 12),
              DashboardConnectionCard(telemetry: state.telemetry),
            ],
            if (showLocationCard) ...[
              const SizedBox(height: 12),
              DashboardLocationCard(state: state),
            ],
            const SizedBox(height: 12),
            KeyedSubtree(
              key: anchors[GeoTargetId.dashboardTrendChart],
              child: DashboardTrendCard(state: state),
            ),
            if (kDebugMode && AppConfig.useMock) ...[
              const SizedBox(height: 12),
              const DashboardDebugPanel(),
            ],
          ],
        ),
      ),
    );
  }
}
