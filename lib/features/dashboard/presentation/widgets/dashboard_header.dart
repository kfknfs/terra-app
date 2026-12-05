import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../../auth/domain/app_user.dart';
import '../../domain/dashboard_condition.dart';
import '../dashboard_style.dart';

/// Header Dashboard: logo, identitas node, pill kondisi, dan avatar pengguna.
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.user,
    required this.condition,
  });

  final AppUser user;
  final DashboardCondition condition;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: palette.brightness == Brightness.dark
                ? null
                : [
                    BoxShadow(
                      color: colors.cardShadow,
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Image.asset(
            'assets/images/Logo.png',
            width: 40,
            height: 40,
            filterQuality: FilterQuality.high,
            semanticLabel: 'Logo TERRA',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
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
              const SizedBox(height: 3),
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
        const SizedBox(width: 8),
        _UserAvatar(name: user.namaTampilan),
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

    return Container(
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

class _UserAvatar extends StatelessWidget {
  const _UserAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final initial = formatInitial(name);

    return Tooltip(
      message: name,
      child: Semantics(
        label: 'Pengguna $name',
        image: true,
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: colors.avatarSurface,
            border: Border.all(color: colors.avatarBorder, width: 1.2),
          ),
          child: Text(
            initial,
            style: TextStyle(
              fontSize: 14,
              height: 1,
              fontWeight: FontWeight.w700,
              color: colors.avatarText,
            ),
          ),
        ),
      ),
    );
  }
}
