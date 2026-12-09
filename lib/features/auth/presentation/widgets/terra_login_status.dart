import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/theme/theme_mode_provider.dart';

/// Baris atas layar masuk: identifikasi stasiun statis (jujur, tanpa status
/// palsu) dan tombol ganti tema.
class TerraLoginStatusRow extends StatelessWidget {
  const TerraLoginStatusRow({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TerraStatusPill(scale: scale),
        const Spacer(),
        TerraThemeToggle(scale: scale),
      ],
    );
  }
}

/// Penanda identitas stasiun statis (bukan klaim status koneksi langsung).
class TerraStatusPill extends StatelessWidget {
  const TerraStatusPill({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      height: 32 * scale,
      padding: EdgeInsets.symmetric(horizontal: 10 * scale),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.terrain_outlined,
            size: 14 * scale,
            color: palette.textMuted,
          ),
          SizedBox(width: 7 * scale),
          Text(
            'NODE-01 · LEWS',
            style: TerraTypography.monoLabel(
              palette.textSecondary,
              size: 11,
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol bulat untuk mengganti tema terang/gelap secara langsung.
class TerraThemeToggle extends ConsumerWidget {
  const TerraThemeToggle({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tooltip = isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap';

    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: tooltip,
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: 44 * scale,
            child: Material(
              color: palette.surface,
              shape: CircleBorder(side: BorderSide(color: palette.line)),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  ref.read(themeModeProvider.notifier).toggle();
                },
                child: Icon(
                  isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                  size: 19 * scale,
                  color: palette.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
