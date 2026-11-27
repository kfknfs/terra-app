import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../providers/auth_providers.dart';
import 'auth_error_messages.dart';

/// Layar masuk sesuai frame Figma `Login`.
///
/// Seluruh ukuran mengikuti kanvas 360 x 800 pada dokumen desain, lalu dibuat
/// responsif dengan batas lebar konten dan area gulir untuk layar pendek.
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
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final warnaLatar = palette.brightness == Brightness.dark
        ? const Color(0xFF3B82F6)
        : Colors.white;

    return Scaffold(
      backgroundColor: palette.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _LatarLoginPainter(warna: warnaLatar),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final jarakAtas = (constraints.maxHeight * 0.11).clamp(
                  40.0,
                  104.0,
                );
                final jarakTengah = (constraints.maxHeight * 0.18).clamp(
                  48.0,
                  170.0,
                );

                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SizedBox(height: jarakAtas),
                                  _LogoBadge(palette: palette),
                                  const SizedBox(height: 22),
                                  Text(
                                    'TERRA',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 32,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 3,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Tracking Earth Risk & Real-time Alert',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  SizedBox(height: jarakTengah),
                                  Text(
                                    'Selamat datang',
                                    style: TextStyle(
                                      color: palette.textPrimary,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Masuk dengan akun Google untuk memantau '
                                    'kondisi lereng, melihat riwayat, dan '
                                    'menerima peringatan dini secara '
                                    'real-time.',
                                    style: TextStyle(
                                      color: palette.textSecondary,
                                      fontSize: 13.5,
                                      height: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  _TombolGoogle(
                                    sedangMasuk: _sedangMasuk,
                                    onPressed: _masukDenganGoogle,
                                  ),
                                  const SizedBox(height: 18),
                                  _CatatanFirebase(palette: palette),
                                  const SizedBox(height: 24),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                      child: _FooterLogin(palette: palette),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tiga lingkaran dekoratif di balik logo, mengikuti frame desain.
class _LatarLoginPainter extends CustomPainter {
  const _LatarLoginPainter({required this.warna});

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final pusat = Offset(size.width / 2, size.width / 2);
    final skala = size.width / 360;
    final kuas = Paint()..style = PaintingStyle.fill;

    const lapisan = <(double, double)>[(210, 0.07), (150, 0.09), (95, 0.13)];

    for (final (radius, opasitas) in lapisan) {
      kuas.color = warna.withValues(alpha: opasitas);
      canvas.drawCircle(pusat, radius * skala, kuas);
    }
  }

  @override
  bool shouldRepaint(covariant _LatarLoginPainter oldDelegate) {
    return oldDelegate.warna != warna;
  }
}

class _LogoBadge extends StatelessWidget {
  const _LogoBadge({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox.square(
        dimension: 96,
        child: Stack(
          alignment: Alignment.center,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.accent.withValues(alpha: 0.10),
              ),
              child: const SizedBox.expand(),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.accent.withValues(alpha: 0.16),
              ),
              child: const SizedBox.square(dimension: 76),
            ),
            Icon(
              Icons.terrain_rounded,
              size: 34,
              color: palette.brightness == Brightness.dark
                  ? Colors.white
                  : palette.accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _TombolGoogle extends StatelessWidget {
  const _TombolGoogle({required this.sedangMasuk, required this.onPressed});

  final bool sedangMasuk;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    const warnaTeks = Color(0xFF0F172A);

    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: sedangMasuk ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: warnaTeks,
          disabledBackgroundColor: Colors.white.withValues(alpha: 0.72),
          elevation: palette.brightness == Brightness.dark ? 0 : 1,
          shadowColor: Colors.black26,
          side: palette.brightness == Brightness.dark
              ? BorderSide.none
              : BorderSide(color: palette.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20),
        ),
        child: sedangMasuk
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: warnaTeks,
                ),
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _GoogleGlyph(size: 20),
                  SizedBox(width: 12),
                  Text(
                    'Masuk dengan Google',
                    style: TextStyle(
                      color: warnaTeks,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CatatanFirebase extends StatelessWidget {
  const _CatatanFirebase({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: palette.textMuted,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Autentikasi lewat Firebase. Data sensor hanya bisa dilihat oleh '
            'akun yang sudah masuk.',
            style: TextStyle(
              color: palette.textMuted,
              fontSize: 11.5,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _FooterLogin extends StatelessWidget {
  const _FooterLogin({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'POLINES \u2022 D3 Teknik Informatika \u2022 IK-2B',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.textMuted,
            fontSize: 10,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Praktikum Internet of Things',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: palette.textMuted,
            fontSize: 10,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

/// Logo Google empat warna yang digambar langsung tanpa aset tambahan.
class _GoogleGlyph extends StatelessWidget {
  const _GoogleGlyph({this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _GoogleGlyphPainter(),
    );
  }
}

class _GoogleGlyphPainter extends CustomPainter {
  const _GoogleGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final jariJari = size.width / 2;
    final tebal = jariJari * 0.58;
    final kotak = Rect.fromCircle(
      center: Offset(jariJari, jariJari),
      radius: jariJari - tebal / 2,
    );
    final kuas = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = tebal;

    void busur(double mulai, Color warna) {
      kuas.color = warna;
      canvas.drawArc(kotak, mulai, 1.5708, false, kuas);
    }

    busur(0.7854, const Color(0xFF34A853)); // hijau, bawah
    busur(2.3562, const Color(0xFFFBBC05)); // kuning, kiri
    busur(3.9270, const Color(0xFFEA4335)); // merah, atas
    busur(5.4978, const Color(0xFF4285F4)); // biru, kanan atas

    // Palang biru khas huruf G.
    canvas.drawRect(
      Rect.fromLTRB(
        jariJari,
        jariJari - tebal / 2,
        size.width,
        jariJari + tebal / 2,
      ),
      Paint()..color = const Color(0xFF4285F4),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
