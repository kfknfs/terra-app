import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/utils/number_format.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/providers/auth_providers.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../../dashboard/presentation/widgets/dashboard_card.dart';
import '../../dashboard/presentation/widgets/dashboard_header.dart';
import '../../dashboard/providers/dashboard_providers.dart';

/// Halaman Tentang: identitas aplikasi, profil, pemilih tema, referensi,
/// tim pengembang, dan tombol keluar.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final condition = ref.watch(
      dashboardViewModelProvider.select((state) => state.condition),
    );
    final themeMode = ref.watch(themeModeProvider);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: dashboardPageGradient(palette, condition),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            DashboardHeader(user: user, condition: condition),
            const SizedBox(height: 18),
            _BrandCard(palette: palette),
            const SizedBox(height: 12),
            _ProfileCard(user: user),
            const SizedBox(height: 12),
            _AppearanceCard(themeMode: themeMode),
            const SizedBox(height: 12),
            const _ReferenceCard(),
            const SizedBox(height: 12),
            const _TeamCard(),
            const SizedBox(height: 14),
            _SignOutButton(onPressed: () => _signOut(context, ref)),
            const SizedBox(height: 14),
            Text(
              'POLINES · D3 Teknik Informatika · Praktikum IoT Semester 3\n'
              'Dosen: Liliek Triyono, S.T., M.Kom.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.5,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on Object catch (error) {
      if (!context.mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal keluar: $error')));
    }
  }
}

class _BrandCard extends StatelessWidget {
  const _BrandCard({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    final dark = palette.brightness == Brightness.dark;
    final accent = palette.accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: dark ? 0.62 : 0.55),
              palette.surface,
            ),
            Color.alphaBlend(
              accent.withValues(alpha: dark ? 0.24 : 0.26),
              palette.surface,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Image.asset(
              'assets/images/Logo.png',
              fit: BoxFit.cover,
              semanticLabel: 'Logo TERRA',
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'TERRA',
            style: TextStyle(
              fontSize: 28,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: 4,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tracking Earth Risk & Real-time Alert',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _BrandChip(label: 'v1.0.0'),
              _BrandChip(label: 'Flutter 3.x'),
              _BrandChip(label: 'Firebase RTDB'),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandChip extends StatelessWidget {
  const _BrandChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: palette.dashboard.chipSurface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: palette.dashboard.chipBorder.withValues(alpha: 0.75),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          height: 1,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return DashboardCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: colors.avatarSurface,
              border: Border.all(color: colors.avatarBorder, width: 1.2),
            ),
            child: Text(
              formatInitial(user.namaTampilan),
              style: TextStyle(
                fontSize: 19,
                height: 1,
                fontWeight: FontWeight.w700,
                color: colors.avatarText,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.namaTampilan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Masuk dengan akun Google',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.2,
                    color: palette.textMuted,
                  ),
                ),
                if (user.email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.2,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard({required this.themeMode});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.palette_outlined,
            title: 'Tampilan',
            color: palette.accent,
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.dashboard.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.dashboard.cardBorder),
            ),
            child: Row(
              children: [
                _ThemeOption(
                  mode: ThemeMode.light,
                  label: 'Terang',
                  icon: Icons.light_mode_outlined,
                  selected: themeMode == ThemeMode.light,
                ),
                _ThemeOption(
                  mode: ThemeMode.dark,
                  label: 'Gelap',
                  icon: Icons.dark_mode_outlined,
                  selected: themeMode == ThemeMode.dark,
                ),
                _ThemeOption(
                  mode: ThemeMode.system,
                  label: 'Sistem',
                  icon: Icons.desktop_windows_outlined,
                  selected: themeMode == ThemeMode.system,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Pilihan tema disimpan di perangkat. "Sistem" mengikuti '
            'pengaturan ponsel.',
            style: TextStyle(
              fontSize: 11,
              height: 1.45,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends ConsumerWidget {
  const _ThemeOption({
    required this.mode,
    required this.label,
    required this.icon,
    required this.selected,
  });

  final ThemeMode mode;
  final String label;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final onAccent = Theme.of(context).colorScheme.onPrimary;
    final color = selected ? onAccent : palette.textMuted;

    return Expanded(
      child: InkWell(
        onTap: () => ref.read(themeModeProvider.notifier).setMode(mode),
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? palette.accent : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferenceCard extends StatelessWidget {
  const _ReferenceCard();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.menu_book_outlined,
            title: 'Referensi Jurnal Utama',
            color: palette.accent,
          ),
          const SizedBox(height: 12),
          Text(
            'Amirthavarshini, R., Shamil, A. I. M., Raaj, P. S. A., & '
            'Kanimozhi, G. (2026). Harnessing LoRa for real-time landslide '
            'monitoring and early alerts in Kerala\'s terrain. Geoscience '
            'Frontiers, 17, 102242.',
            style: TextStyle(
              fontSize: 12,
              height: 1.55,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.accent.withValues(alpha: 0.24)),
            ),
            child: Text(
              'DOI 10.1016/j.gsf.2025.102242 · Q1 · Open Access',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: palette.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final members = [
      _member('Jizdan Yuflikh R.', 'Ketua / Firmware', palette.accent),
      _member('Haqqi Raya S.', 'Hardware / Liaison', palette.safe),
      _member('Kafka Nafisa', 'Flutter Mobile', colors.chartVibration),
      _member('Anisa Aulia', 'Geoteknik / QA', palette.warning),
      _member(
        'Nazriel Farras K.P.S',
        'Mekanikal / Media',
        colors.chartMoisture,
      ),
      _member('Raffael Deannova I.F', 'QoS / ML', palette.danger),
    ];

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.groups_outlined,
            title: 'Tim Pengembang · IK-2B',
            color: palette.accent,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < members.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _MemberRow(member: members[i]),
          ],
        ],
      ),
    );
  }

  _TeamMember _member(String name, String role, Color color) {
    return _TeamMember(name: name, role: role, color: color);
  }
}

class _TeamMember {
  const _TeamMember({
    required this.name,
    required this.role,
    required this.color,
  });

  final String name;
  final String role;
  final Color color;
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final _TeamMember member;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final color = member.color;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.14),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Text(
            formatInitial(member.name),
            style: TextStyle(
              fontSize: 14,
              height: 1,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                member.role,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.2,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.danger,
          backgroundColor: palette.danger.withValues(alpha: 0.08),
          side: BorderSide(color: palette.danger.withValues(alpha: 0.55)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text(
          'Keluar',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
