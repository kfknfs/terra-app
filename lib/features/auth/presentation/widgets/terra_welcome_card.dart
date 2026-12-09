import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import 'terra_google_button.dart';
import 'terra_login_footer.dart';

/// Kartu putih/biru tua yang memuat ajakan masuk dan tombol Google.
///
/// Struktur mengikuti desain awal v1.2.0, tanpa chip fitur dekoratif dan tanpa
/// kotak catatan panjang agar layar masuk tetap lega di perangkat 360 dp.
class TerraWelcomeCard extends StatelessWidget {
  const TerraWelcomeCard({
    super.key,
    required this.scale,
    required this.isLoading,
    required this.onGooglePressed,
  });

  final double scale;
  final bool isLoading;
  final VoidCallback onGooglePressed;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.login;
    final isDark = palette.brightness == Brightness.dark;
    final radius = Radius.circular(32 * scale);
    final cardShape = BorderRadius.vertical(top: radius);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: cardShape,
        boxShadow: [
          BoxShadow(
            color: colors.cardShadow,
            blurRadius: (isDark ? 24 : 30) * scale,
            offset: Offset(0, -6 * scale),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: cardShape,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border(
              top: BorderSide(color: colors.surfaceBorder, width: 1),
            ),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  25 * scale,
                  (isDark ? 30 : 47) * scale,
                  25 * scale,
                  22 * scale + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat datang',
                      style: TextStyle(
                        fontSize: 28,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: colors.heading,
                      ),
                    ),
                    SizedBox(height: 3 * scale),
                    Text(
                      'Masuk dengan akun Google untuk memantau kondisi lereng, '
                      'melihat riwayat, dan menerima peringatan dini secara '
                      'real-time.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.65,
                        color: colors.body,
                      ),
                    ),
                    SizedBox(height: (isDark ? 18 : 25) * scale),
                    TerraGoogleButton(
                      isLoading: isLoading,
                      onPressed: onGooglePressed,
                      scale: scale,
                    ),
                    SizedBox(height: (isDark ? 22 : 24) * scale),
                    Divider(height: 1, thickness: 1, color: colors.divider),
                    SizedBox(height: (isDark ? 14 : 16) * scale),
                    SizedBox(
                      width: double.infinity,
                      child: TerraLoginFooter(scale: scale),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
