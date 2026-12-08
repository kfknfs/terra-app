import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/terra_skeleton.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../../dashboard/presentation/widgets/dashboard_card.dart';
import '../../dashboard/presentation/widgets/dashboard_header.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../data/history_export_gateway.dart';
import '../domain/history_csv_exporter.dart';
import '../domain/history_entry.dart';
import '../domain/history_filter.dart';
import '../providers/history_providers.dart';
import 'widgets/history_entry_card.dart';
import 'widgets/history_filter_bar.dart';

/// Layar tab Riwayat yang menampilkan 10 perubahan status terbaru dari
/// `/history` lengkap dengan filter Semua, Aman, Waspada, dan Bahaya serta
/// ekspor CSV laporan kejadian.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, required this.user, this.onOpenAbout});

  final AppUser user;
  final VoidCallback? onOpenAbout;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  bool _isExporting = false;

  Future<void> _exportCsv(List<HistoryEntry> entries) async {
    if (_isExporting || entries.isEmpty) {
      return;
    }
    setState(() => _isExporting = true);
    try {
      final now = ref.read(clockProvider)();
      final outcome = await ref.read(historyExportGatewayProvider).exportCsv(
        fileName: buildHistoryCsvFileName(now),
        csvContent: buildHistoryCsv(entries),
        subject: 'Laporan Riwayat TERRA (${entries.length} entri)',
      );
      if (!mounted) {
        return;
      }
      final message = outcome == HistoryExportOutcome.shared
          ? 'Laporan CSV siap dibagikan.'
          : 'Laporan CSV disalin ke papan klip.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } on Object catch (error) {
      debugPrint('TERRA: gagal ekspor CSV: $error');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Gagal mengekspor laporan CSV. Coba beberapa saat lagi.',
            ),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = ref.watch(
      dashboardViewModelProvider.select((state) => state.condition),
    );
    final historyAsync = ref.watch(historyEntriesProvider);
    final activeFilter = ref.watch(historyFilterProvider);
    final exportable = historyAsync.maybeWhen(
      data: (entries) => filterHistoryEntries(entries, activeFilter),
      orElse: () => const <HistoryEntry>[],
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
            DashboardHeader(
              user: widget.user,
              condition: condition,
              onAvatarTap: widget.onOpenAbout,
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Riwayat Status',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 26,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _ExportCsvButton(
                  enabled: !_isExporting && exportable.isNotEmpty,
                  isExporting: _isExporting,
                  onPressed: () => unawaited(_exportCsv(exportable)),
                ),
              ],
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

class _ExportCsvButton extends StatelessWidget {
  const _ExportCsvButton({
    required this.enabled,
    required this.isExporting,
    required this.onPressed,
  });

  final bool enabled;
  final bool isExporting;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return Tooltip(
      message: 'Ekspor riwayat ke CSV',
      child: OutlinedButton.icon(
        onPressed: enabled ? onPressed : null,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          backgroundColor: colors.card,
          foregroundColor: palette.accent,
          disabledForegroundColor: palette.textMuted.withValues(alpha: 0.55),
          side: BorderSide(
            color: enabled
                ? palette.accent.withValues(alpha: 0.36)
                : colors.cardBorder,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          tapTargetSize: MaterialTapTargetSize.padded,
        ),
        icon: isExporting
            ? SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: palette.accent,
                ),
              )
            : const Icon(Icons.ios_share_rounded, size: 15),
        label: Text(
          isExporting ? 'Menyiapkan...' : 'Ekspor CSV',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DashboardCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.2,
                  color: palette.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Memuat riwayat status...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const TerraHistorySkeletonList(),
      ],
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
