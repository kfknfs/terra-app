import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/theme_mode_provider.dart';

/// Baris status di atas halaman: pil "Sistem Aktif" dan tombol tema.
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

/// Pil status statis "Sistem Aktif".
class TerraStatusPill extends StatelessWidget {
  const TerraStatusPill({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final colors = TerraPalette.of(context).login;

    return Container(
      height: 34 * scale,
      padding: EdgeInsets.symmetric(horizontal: 14 * scale),
      decoration: BoxDecoration(
        color: colors.pillSurface,
        borderRadius: BorderRadius.circular(17 * scale),
        border: Border.all(color: colors.pillBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8 * scale,
            height: 8 * scale,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.pillDot,
            ),
          ),
          SizedBox(width: 9 * scale),
          Text(
            'Sistem Aktif',
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 12,
              height: 1,
              letterSpacing: 0.2,
              fontWeight: FontWeight.w600,
              color: colors.pillText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol bulat untuk mengganti tema terang/gelap.
///
/// Ikon menunjukkan tema tujuan: matahari saat mode gelap (menuju terang) dan
/// bulan saat mode terang (menuju gelap). Acuannya brightness yang sedang
/// tampil, sehingga tetap benar ketika aplikasi memakai [ThemeMode.system].
class TerraThemeToggle extends ConsumerWidget {
  const TerraThemeToggle({super.key, this.scale = 1});

  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = TerraPalette.of(context).login;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tooltip = isDark ? 'Ganti ke tema terang' : 'Ganti ke tema gelap';

    return Tooltip(
      message: tooltip,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: tooltip,
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: isDark
                  ? null
                  : [
                      BoxShadow(
                        color: colors.cardShadow,
                        blurRadius: 16 * scale,
                        offset: Offset(0, 4 * scale),
                      ),
                    ],
            ),
            child: SizedBox.square(
              dimension: 46 * scale,
              child: Material(
                color: colors.iconSurface,
                shape: CircleBorder(side: BorderSide(color: colors.iconBorder)),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () {
                    ref.read(themeModeProvider.notifier).toggle();
                  },
                  child: Icon(
                    isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                    size: 21 * scale,
                    color: colors.iconColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
