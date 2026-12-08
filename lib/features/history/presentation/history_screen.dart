import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../../core/utils/number_format.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../../dashboard/presentation/widgets/dashboard_card.dart';
import '../../dashboard/presentation/widgets/dashboard_header.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../domain/history_entry.dart';
import '../domain/history_filter.dart';
import '../providers/history_providers.dart';
import 'widgets/history_entry_card.dart';
import 'widgets/history_filter_bar.dart';

/// Layar tab Riwayat yang menampilkan 10 perubahan status terbaru dari
/// `/history` lengkap dengan filter Semua, Aman, Waspada, dan Bahaya.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key, required this.user, this.onOpenAbout});

  final AppUser user;
  final VoidCallback? onOpenAbout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final condition = ref.watch(
      dashboardViewModelProvider.select((state) => state.condition),
    );
    final historyAsync = ref.watch(historyEntriesProvider);
    final activeFilter = ref.watch(historyFilterProvider);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: dashboardPageGradient(palette, condition),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            DashboardHeader(
              user: user,
              condition: condition,
              onAvatarTap: onOpenAbout,
            ),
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
              _subtitleText(historyAsync, activeFilter),
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            _InfoNote(palette: palette),
            const SizedBox(height: 14),
            HistoryFilterBar(
              selected: activeFilter,
              onSelected: (filter) =>
                  ref.read(historyFilterProvider.notifier).select(filter),
            ),
            const SizedBox(height: 14),
            ..._contentSection(
              palette: palette,
              historyAsync: historyAsync,
              activeFilter: activeFilter,
              onResetFilter: () => ref
                  .read(historyFilterProvider.notifier)
                  .select(HistoryFilter.semua),
              onRetry: () => ref.invalidate(historyEntriesProvider),
            ),
          ],
        ),
      ),
    );
  }

  String _subtitleText(
    AsyncValue<List<HistoryEntry>> historyAsync,
    HistoryFilter activeFilter,
  ) {
    return historyAsync.when(
      loading: () => 'Memuat perubahan status terakhir...',
      error: (_, _) => 'Gagal memuat perubahan status dari Firebase.',
      data: (entries) {
        if (entries.isEmpty) {
          return 'Perubahan status terakhir akan tampil di sini.';
        }

        final latestDate = entries.first.timestampDate;
        final dateSuffix = latestDate != null
            ? ' · ${formatDateId(latestDate)}'
            : '';

        if (activeFilter == HistoryFilter.semua) {
          return '${entries.length} perubahan status terakhir$dateSuffix';
        }

        final filteredCount = filterHistoryEntries(entries, activeFilter).length;
        return '$filteredCount dari ${entries.length} perubahan terakhir'
            '$dateSuffix';
      },
    );
  }

  List<Widget> _contentSection({
    required TerraPalette palette,
    required AsyncValue<List<HistoryEntry>> historyAsync,
    required HistoryFilter activeFilter,
    required VoidCallback onResetFilter,
    required VoidCallback onRetry,
  }) {
    return historyAsync.when(
      loading: () => [_LoadingCard(palette: palette)],
      error: (error, _) => [
        _ErrorCard(
          palette: palette,
          message: _errorMessage(error),
          onRetry: onRetry,
        ),
      ],
      data: (entries) {
        if (entries.isEmpty) {
          return [_EmptyCard(palette: palette)];
        }

        final filtered = filterHistoryEntries(entries, activeFilter);
        if (filtered.isEmpty) {
          return [
            _FilteredEmptyCard(
              palette: palette,
              filter: activeFilter,
              totalCount: entries.length,
              onReset: onResetFilter,
            ),
          ];
        }

        final latestId = entries.first.id;
        return [
          for (var i = 0; i < filtered.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            HistoryEntryCard(
              entry: filtered[i],
              isLatest: filtered[i].id == latestId,
            ),
          ],
        ];
      },
    );
  }

  String _errorMessage(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('permission-denied') ||
        text.contains('permission_denied')) {
      return 'Akses ke data riwayat ditolak. Pastikan akun sudah masuk dan '
          'aturan Firebase RTDB mengizinkan pembacaan.';
    }
    return 'Gagal memuat riwayat status dari Firebase. Periksa koneksi '
        'internet lalu coba lagi.';
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    final dark = palette.brightness == Brightness.dark;
    final fill = Color.alphaBlend(
      palette.accent.withValues(alpha: dark ? 0.08 : 0.07),
      palette.dashboard.card,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.accent.withValues(alpha: 0.32)),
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

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      child: Column(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Memuat riwayat status...',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
      child: Column(
        children: [
          Icon(Icons.history_rounded, size: 36, color: palette.textMuted),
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
    );
  }
}

class _FilteredEmptyCard extends StatelessWidget {
  const _FilteredEmptyCard({
    required this.palette,
    required this.filter,
    required this.totalCount,
    required this.onReset,
  });

  final TerraPalette palette;
  final HistoryFilter filter;
  final int totalCount;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(
            Icons.filter_list_off_rounded,
            size: 32,
            color: palette.textMuted,
          ),
          const SizedBox(height: 10),
          Text(
            'Tidak ada riwayat ${filter.label}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tidak ditemukan status ${filter.label.toUpperCase()} dalam '
            '$totalCount perubahan terakhir.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: palette.textMuted,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: onReset,
            style: OutlinedButton.styleFrom(
              foregroundColor: palette.accent,
              side: BorderSide(color: palette.accent.withValues(alpha: 0.45)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            child: const Text(
              'Tampilkan semua',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.palette,
    required this.message,
    required this.onRetry,
  });

  final TerraPalette palette;
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return DashboardCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(Icons.error_outline_rounded, size: 34, color: palette.danger),
          const SizedBox(height: 10),
          Text(
            'Gagal memuat riwayat',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: palette.dashboard.retryButton,
              foregroundColor: palette.dashboard.retryButtonText,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text(
              'Coba lagi',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
