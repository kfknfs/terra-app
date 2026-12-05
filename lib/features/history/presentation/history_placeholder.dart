import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../../dashboard/presentation/widgets/dashboard_card.dart';
import '../../dashboard/presentation/widgets/dashboard_header.dart';
import '../../dashboard/providers/dashboard_providers.dart';

/// Placeholder rapi untuk tab Riwayat.
///
/// Struktur header, catatan aturan, filter, dan keadaan kosong sudah mengikuti
/// desain. Daftar perubahan status akan diisi pada tahap berikutnya.
class HistoryPlaceholder extends ConsumerWidget {
  const HistoryPlaceholder({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final condition = ref.watch(
      dashboardViewModelProvider.select((state) => state.condition),
    );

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
            const SizedBox(height: 20),
            Text(
              'Riwayat Status',
              style: TextStyle(
                fontSize: 26,
                height: 1.1,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              'Perubahan status terakhir akan tampil di sini.',
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            _InfoNote(palette: palette),
            const SizedBox(height: 14),
            const _FilterRow(),
            const SizedBox(height: 14),
            DashboardCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
              child: Column(
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 36,
                    color: palette.textMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada riwayat',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Riwayat akan tercatat otomatis saat node mengirim '
                    'perubahan status ke Firebase.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: palette.textMuted,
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

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.dashboard.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: palette.accent),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Riwayat hanya mencatat saat status berubah, bukan setiap '
              'pembacaan. Nilai yang tampil adalah pembacaan saat perubahan '
              'terjadi.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: palette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow();

  static const _labels = ['Semua', 'Aman', 'Waspada', 'Bahaya'];

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < _labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: i == 0 ? palette.accent : palette.dashboard.chipSurface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: i == 0 ? palette.accent : palette.dashboard.chipBorder,
                ),
              ),
              child: Text(
                _labels[i],
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  color: i == 0
                      ? Theme.of(context).colorScheme.onPrimary
                      : palette.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
