import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../providers/auth_providers.dart';
import 'auth_error_messages.dart';
import 'widgets/terra_brand_block.dart';
import 'widgets/terra_login_background.dart';
import 'widgets/terra_login_hero_text.dart';
import 'widgets/terra_login_status.dart';
import 'widgets/terra_welcome_card.dart';

/// Layar masuk sesuai frame Figma `login gelap` dan `login terang`.
///
/// Logic autentikasi tidak berubah: provider Riverpod, handler Google,
/// indikator loading, dan pemetaan pesan error tetap seperti sebelumnya.
/// Seluruh ukuran mengikuti kanvas 390 x 800 lalu diskalakan ringan agar aman
/// pada layar 360 px dan tetap rapi di layar lebar.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _sedangMasuk = false;

  Future<void> _masukDenganGoogle() async {
    if (_sedangMasuk) {
      return;
    }

    setState(() => _sedangMasuk = true);

    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
    } on Object catch (error) {
      if (!mounted) {
        return;
      }
      _tampilkanPesan(pesanKegagalanAuth(error));
    } finally {
      if (mounted) {
        setState(() => _sedangMasuk = false);
      }
    }
  }

  void _tampilkanPesan(String pesan) {
    final palette = TerraPalette.of(context);

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(pesan, style: TextStyle(color: palette.textPrimary)),
          backgroundColor: palette.surfaceAlt,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: palette.line),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: palette.login.surface,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: palette.login.backgroundTop,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                palette.login.backgroundTop,
                palette.login.backgroundMiddle,
              ],
            ),
          ),
          child: SafeArea(
            // Kartu menempel ke dasar layar; padding gesture bar ditambahkan
            // di dalam footer kartu.
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final contentWidth = constraints.maxWidth > 430
                    ? 430.0
                    : constraints.maxWidth;
                final scale = (contentWidth / 390).clamp(0.9, 1.12).toDouble();

                return Center(
                  child: SizedBox(
                    width: contentWidth,
                    child: CustomScrollView(
                      slivers: [
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(height: 10 * scale),
                              Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 22 * scale,
                                ),
                                child: TerraLoginStatusRow(scale: scale),
                              ),
                              Expanded(
                                child: Stack(
                                  children: [
                                    const Positioned.fill(
                                      child: IgnorePointer(
                                        child: TerraLoginBackground(),
                                      ),
                                    ),
                                    Center(
                                      child: Padding(
                                        padding: EdgeInsets.fromLTRB(
                                          22 * scale,
                                          20 * scale,
                                          22 * scale,
                                          12 * scale,
                                        ),
                                        child: Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              TerraBrandBlock(scale: scale),
                                              SizedBox(height: 18.5 * scale),
                                              TerraLoginHeroText(
                                                showSubtitle: !isDark,
                                                scale: scale,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TerraWelcomeCard(
                                scale: scale,
                                isLoading: _sedangMasuk,
                                onGooglePressed: _masukDenganGoogle,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
