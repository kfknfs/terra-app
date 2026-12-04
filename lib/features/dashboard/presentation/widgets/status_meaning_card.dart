import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../data/models/node_status.dart';

/// Kartu "Arti Status" dengan 3 sub-kartu ber-aksen bar semantik sesuai Figma.
///
/// Tidak mencantumkan angka ambang batas agar tetap selaras dengan prinsip
/// aplikasi hanya menampilkan status dari firmware.
class StatusMeaningCard extends StatelessWidget {
  const StatusMeaningCard({super.key, required this.activeStatus});

  final NodeStatus? activeStatus;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.line),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: isDark ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: palette.accent,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Arti Status',
                style: TextStyle(
                  color: palette.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _StatusMeaningTile(
            status: NodeStatus.aman,
            icon: Icons.verified_user_outlined,
            accent: palette.safe,
            textColor: palette.safeText,
            isActive: activeStatus == NodeStatus.aman,
          ),
          const SizedBox(height: 10),
          _StatusMeaningTile(
            status: NodeStatus.waspada,
            icon: Icons.warning_amber_rounded,
            accent: palette.warning,
            textColor: palette.warningText,
            isActive: activeStatus == NodeStatus.waspada,
          ),
          const SizedBox(height: 10),
          _StatusMeaningTile(
            status: NodeStatus.bahaya,
            icon: Icons.error_outline_rounded,
            accent: palette.danger,
            textColor: palette.dangerText,
            isActive: activeStatus == NodeStatus.bahaya,
          ),
        ],
      ),
    );
  }
}

class _StatusMeaningTile extends StatelessWidget {
  const _StatusMeaningTile({
    required this.status,
    required this.icon,
    required this.accent,
    required this.textColor,
    required this.isActive,
  });

  final NodeStatus status;
  final IconData icon;
  final Color accent;
  final Color textColor;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final badgeTextColor = isDark ? const Color(0xFF080D1A) : Colors.white;

    final bgColor = isActive
        ? accent.withValues(alpha: isDark ? 0.13 : 0.09)
        : (isDark
              ? palette.surfaceAlt.withValues(alpha: 0.55)
              : palette.surfaceAlt);

    final borderColor = isActive
        ? accent.withValues(alpha: isDark ? 0.55 : 0.45)
        : palette.line;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3.5,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, size: 15, color: textColor),
                      const SizedBox(width: 6),
                      Text(
                        status.label,
                        style: TextStyle(
                          color: textColor,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      if (isActive) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: accent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Saat ini',
                            style: TextStyle(
                              color: badgeTextColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    status.artiSingkat,
                    style: TextStyle(
                      color: palette.textSecondary,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
