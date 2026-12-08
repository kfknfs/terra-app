import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/widgets/terra_user_avatar.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/dashboard_condition.dart';
import '../dashboard_style.dart';

/// Header Dashboard: logo, identitas node, pill kondisi, dan avatar pengguna.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.user,
    required this.condition,
    this.onAvatarTap,
  });

  final AppUser user;
  final DashboardCondition condition;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    final logoCache = (36 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(48, 192);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            boxShadow: palette.brightness == Brightness.dark
                ? null
                : [
                    BoxShadow(
                      color: colors.cardShadow,
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Image.asset(
              'assets/images/terra_logo_badge.png',
              width: 36,
              height: 36,
              cacheWidth: logoCache,
              cacheHeight: logoCache,
              gaplessPlayback: true,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.high,
              semanticLabel: 'Logo TERRA',
            ),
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
                style: TextStyle(
                  fontSize: 16,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                SensorLabels.node,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.2,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _ConditionPill(condition: condition),
        SizedBox(width: onAvatarTap != null ? 4 : 8),
        TerraUserAvatar(user: user, size: 36, onTap: onAvatarTap),
      ],
    );
  }
}

class _ConditionPill extends StatelessWidget {
  const _ConditionPill({required this.condition});

  final DashboardCondition condition;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final accent = condition.textColor(palette);
    final soft = condition.soft(palette);
    final duration = TerraMotion.duration(context, TerraMotion.tab);

    return AnimatedContainer(
      duration: duration,
      curve: TerraMotion.curveOut,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: soft,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.24)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
          ),
          const SizedBox(width: 6),
          Text(
            condition.pillLabel,
            maxLines: 1,
            style: TextStyle(
              fontSize: 10.5,
              height: 1,
              fontWeight: FontWeight.w700,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}
