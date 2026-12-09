import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import 'terra_google_button.dart';
import 'terra_login_footer.dart';

/// Panel masuk ringkas di dasar layar tanpa kotak disclaimer berat dan tanpa
/// chip pemasaran dekoratif.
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
    final isDark = palette.brightness == Brightness.dark;
    const cardShape = BorderRadius.vertical(top: Radius.circular(24));

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: cardShape,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: palette.dashboard.cardShadow,
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: cardShape,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: palette.surface,
            border: Border(top: BorderSide(color: palette.line, width: 1)),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  24 * scale,
                  26 * scale,
                  24 * scale,
                  22 * scale + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Selamat datang',
                      style: TerraTypography.title(palette.textPrimary, size: 22),
                    ),
                    SizedBox(height: 6 * scale),
                    Text(
                      'Masuk dengan akun Google untuk memantau sensor lereng, '
                      'riwayat status, dan alarm dini.',
                      style: TerraTypography.body(
                        palette.textSecondary,
                        size: 13.5,
                      ),
                    ),
                    SizedBox(height: 20 * scale),
                    TerraGoogleButton(
                      isLoading: isLoading,
                      onPressed: onGooglePressed,
                      scale: scale,
                    ),
                    SizedBox(height: 14 * scale),
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 14,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Autentikasi Firebase · Akses khusus akun terdaftar',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerraTypography.caption(
                              palette.textMuted,
                              size: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 18 * scale),
                    Divider(height: 1, thickness: 1, color: palette.line),
                    SizedBox(height: 14 * scale),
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
