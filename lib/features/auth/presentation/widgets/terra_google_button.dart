import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';

/// Tombol masuk dengan Google ber-kontras tinggi tanpa glow biru.
class TerraGoogleButton extends StatelessWidget {
  const TerraGoogleButton({
    super.key,
    required this.isLoading,
    required this.onPressed,
    required this.scale,
  });

  final bool isLoading;
  final VoidCallback onPressed;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFFF3F4F6) : const Color(0xFFFFFFFF);
    final fg = const Color(0xFF141619);
    final borderColor = isDark ? const Color(0xFFF3F4F6) : const Color(0xFF141619);

    return TerraTapScale(
      enabled: !isLoading,
      child: SizedBox(
        height: 52 * scale,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: bg,
            foregroundColor: fg,
            disabledBackgroundColor: bg.withValues(alpha: 0.72),
            disabledForegroundColor: fg.withValues(alpha: 0.6),
            elevation: 0,
            padding: EdgeInsets.symmetric(horizontal: 18 * scale),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: borderColor, width: isDark ? 1 : 1.2),
            ),
          ),
          child: isLoading
              ? SizedBox.square(
                  dimension: 20 * scale,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: fg,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/icons/logo_google.png',
                      width: 20,
                      height: 20,
                      cacheWidth: 64,
                      cacheHeight: 64,
                      gaplessPlayback: true,
                      filterQuality: FilterQuality.high,
                      excludeFromSemantics: true,
                    ),
                    SizedBox(width: 12 * scale),
                    Flexible(
                      child: Text(
                        'Masuk dengan Google',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerraTypography.bodyStrong(fg, size: 15),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
