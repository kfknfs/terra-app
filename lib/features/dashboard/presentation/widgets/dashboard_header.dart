import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/domain/app_user.dart';

/// Status ringkas yang ditampilkan pada pil di header Dashboard.
enum HeaderStreamBadge { live, menunggu, error }

/// Header Dashboard mengikuti proporsi frame Figma (lebar 360 dp).
///
/// Kiri: logo TERRA 36x36 + judul & nama node tanpa terpotong.
/// Kanan: pil status stream + avatar inisial pengguna (target sentuh 44x44).
class DashboardHeader extends StatelessWidget {
  const DashboardHeader({
    super.key,
    required this.user,
    required this.badge,
    required this.onAvatarTap,
  });

  final AppUser user;
  final HeaderStreamBadge badge;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox.square(
            dimension: 36,
            child: Image.asset(
              'assets/images/Logo.png',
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
                  color: palette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                SensorLabels.nodeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _StreamStatusPill(badge: badge),
        const SizedBox(width: 4),
        Semantics(
          button: true,
          label: 'Menu akun dan tampilan ${user.namaTampilan}',
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: SizedBox.square(
                dimension: 36,
                child: Material(
                  color: palette.accent.withValues(alpha: isDark ? 0.20 : 0.16),
                  shape: CircleBorder(
                    side: BorderSide(
                      color: palette.accent.withValues(alpha: 0.50),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onAvatarTap,
                    child: Center(
                      child: Text(
                        inisialPengguna(user.namaTampilan),
                        style: TextStyle(
                          color: palette.accent,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StreamStatusPill extends StatelessWidget {
  const _StreamStatusPill({required this.badge});

  final HeaderStreamBadge badge;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    final (label, dotColor, textColor, bgColor) = switch (badge) {
      HeaderStreamBadge.live => (
        'Live',
        palette.safe,
        palette.safeText,
        palette.safe.withValues(alpha: isDark ? 0.14 : 0.16),
      ),
      HeaderStreamBadge.menunggu => (
        'Menunggu',
        palette.accent,
        palette.accent,
        palette.accent.withValues(alpha: isDark ? 0.14 : 0.14),
      ),
      HeaderStreamBadge.error => (
        'Gangguan',
        palette.danger,
        palette.dangerText,
        palette.danger.withValues(alpha: isDark ? 0.14 : 0.14),
      ),
    };

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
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
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
