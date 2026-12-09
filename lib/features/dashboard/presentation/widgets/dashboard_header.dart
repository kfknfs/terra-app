import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/utils/number_format.dart';
import '../../../../core/widgets/terra_user_avatar.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/dashboard_condition.dart';
import '../dashboard_style.dart';

/// Bar atas ramping khusus tab Dashboard: logo TERRA, node, indikator kesegaran
/// sinyal & latensi, serta avatar akun.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.user,
    required this.condition,
    this.dataAge,
    this.latency,
    this.onAvatarTap,
  });

  final AppUser user;
  final DashboardCondition condition;
  final Duration? dataAge;
  final Duration? latency;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final logoCache = (32 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(48, 160);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'assets/images/terra_logo_badge.png',
            width: 32,
            height: 32,
            cacheWidth: logoCache,
            cacheHeight: logoCache,
            gaplessPlayback: true,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            semanticLabel: 'Logo TERRA',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'TERRA',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TerraTypography.bodyStrong(
                  palette.textPrimary,
                  size: 14.5,
                  height: 1.1,
                ).copyWith(letterSpacing: 1.8),
              ),
              const SizedBox(height: 2),
              Text(
                SensorLabels.node,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TerraTypography.monoLabel(
                  palette.textMuted,
                  size: 10.5,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        _LiveFreshnessTag(
          condition: condition,
          latency: latency,
          dataAge: dataAge,
        ),
        SizedBox(width: onAvatarTap != null ? 4 : 6),
        TerraUserAvatar(user: user, size: 32, onTap: onAvatarTap),
      ],
    );
  }
}

class _LiveFreshnessTag extends StatelessWidget {
  const _LiveFreshnessTag({
    required this.condition,
    this.latency,
    this.dataAge,
  });

  final DashboardCondition condition;
  final Duration? latency;
  final Duration? dataAge;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final dotColor = condition.textColor(palette);
    final latText =
        condition.isLive && latency != null && latency!.inMilliseconds > 0
        ? ' · ${formatLatency(latency)}'
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 4.5),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 6),
          Text(
            condition.pillLabel,
            maxLines: 1,
            style: TerraTypography.monoLabel(
              palette.textPrimary,
              size: 11,
              weight: FontWeight.w600,
            ),
          ),
          if (latText.isNotEmpty)
            Text(
              latText,
              maxLines: 1,
              style: TerraTypography.monoLabel(
                palette.textMuted,
                size: 10.5,
                weight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}
