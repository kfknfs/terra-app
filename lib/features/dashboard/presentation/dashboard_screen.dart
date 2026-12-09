import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/terra_palette.dart';
import '../../auth/domain/app_user.dart';
import '../providers/dashboard_providers.dart';
import 'widgets/dashboard_connection_card.dart';
import 'widgets/dashboard_debug_panel.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_hero.dart';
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
    final palette = TerraPalette.of(context);

    return ColoredBox(
      color: palette.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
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
            DashboardHero(
              state: state,
              onRetry: () =>
                  ref.read(dashboardViewModelProvider.notifier).retry(),
            ),
            const SizedBox(height: 12),
            DashboardMetricGrid(state: state),
            if (state.condition.isWaiting) ...[
              const SizedBox(height: 12),
              const DashboardConnectionCard(),
            ],
            const SizedBox(height: 12),
            DashboardTrendCard(state: state),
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
