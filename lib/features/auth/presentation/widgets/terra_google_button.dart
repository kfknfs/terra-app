import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';

/// Tombol masuk dengan Google.
///
/// Tetap memakai callback dan status loading yang sama dengan logic lama,
/// hanya tampilannya yang mengikuti desain awal TERRA.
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
    final colors = TerraPalette.of(context).login;

    return TerraTapScale(
      enabled: !isLoading,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14 * scale),
          boxShadow: [
            BoxShadow(
              color: colors.accentSoft,
              blurRadius: 20 * scale,
              offset: Offset(0, 8 * scale),
            ),
          ],
        ),
        child: SizedBox(
          height: 55 * scale,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.buttonSurface,
              foregroundColor: colors.buttonText,
              disabledBackgroundColor: colors.buttonSurface,
              disabledForegroundColor: colors.buttonText.withValues(alpha: 0.6),
              elevation: 0,
              padding: EdgeInsets.symmetric(horizontal: 18 * scale),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14 * scale),
                side: BorderSide(color: colors.buttonBorder),
              ),
            ),
            child: isLoading
                ? SizedBox.square(
                    dimension: 20 * scale,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: colors.buttonText,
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
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Masuk dengan Google',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                              color: colors.buttonText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
