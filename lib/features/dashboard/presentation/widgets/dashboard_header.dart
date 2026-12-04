import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/theme_mode_provider.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/domain/app_user.dart';

/// Status ringkas yang ditampilkan pada pil di header Dashboard.
enum HeaderStreamBadge { live, menunggu, error }

/// Header Dashboard: logo TERRA, identitas node, pil status, tombol tema,
/// dan avatar pengguna.
class DashboardHeader extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final themeTooltip = isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: 34,
          child: Image.asset(
            'assets/images/Logo.png',
            fit: BoxFit.contain,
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
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                SensorLabels.nodeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: palette.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _StreamStatusPill(badge: badge),
        const SizedBox(width: 6),
        Tooltip(
          message: themeTooltip,
          excludeFromSemantics: true,
          child: Semantics(
            button: true,
            label: themeTooltip,
            child: ExcludeSemantics(
              child: SizedBox.square(
                dimension: 44,
                child: Material(
                  color: palette.surface,
                  shape: CircleBorder(side: BorderSide(color: palette.line)),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => ref.read(themeModeProvider.notifier).toggle(),
                    child: Icon(
                      isDark
                          ? Icons.wb_sunny_outlined
                          : Icons.dark_mode_outlined,
                      size: 19,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Semantics(
          button: true,
          label: 'Menu akun ${user.namaTampilan}',
          child: SizedBox.square(
            dimension: 44,
            child: Material(
              color: palette.accent.withValues(alpha: isDark ? 0.18 : 0.12),
              shape: CircleBorder(
                side: BorderSide(color: palette.accent.withValues(alpha: 0.45)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onAvatarTap,
                child: Center(
                  child: Text(
                    inisialPengguna(user.namaTampilan),
                    style: TextStyle(
                      color: palette.accent,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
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

    final (label, dotColor, textColor, bgColor, borderColor) = switch (badge) {
      HeaderStreamBadge.live => (
        'Live',
        palette.safe,
        palette.safeText,
        palette.safe.withValues(alpha: isDark ? 0.14 : 0.10),
        palette.safe.withValues(alpha: 0.35),
      ),
      HeaderStreamBadge.menunggu => (
        'Menunggu',
        palette.textMuted,
        palette.textSecondary,
        palette.surface,
        palette.line,
      ),
      HeaderStreamBadge.error => (
        'Gangguan',
        palette.danger,
        palette.dangerText,
        palette.danger.withValues(alpha: isDark ? 0.14 : 0.10),
        palette.danger.withValues(alpha: 0.35),
      ),
    };

    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: textColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
