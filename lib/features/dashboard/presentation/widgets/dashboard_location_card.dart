import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../domain/dashboard_view_state.dart';
import '../../domain/terra_geo_math.dart';
import '../../providers/location_providers.dart';
import 'dashboard_card.dart';
import 'terra_location_map_sheet.dart';
import 'terra_osm_map_canvas.dart';

/// Kartu Lokasi Rangkaian (GPS real-time ESP32) & Posisi Pengguna pada Beranda.
///
/// Menampilkan pratinjau peta OpenStreetMap mini, jarak Haversine + arah mata
/// angin, koordinat Node-01 & HP, tombol buka peta interaktif penuh, serta
/// pintasan navigasi Google Maps.
class DashboardLocationCard extends ConsumerWidget {
  const DashboardLocationCard({super.key, required this.state});

  final DashboardViewState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final userLoc = ref.watch(userLocationProvider);
    final telemetry = state.telemetry;

    final hasNodeGps = telemetry != null && telemetry.hasValidGps;
    final nodePoint = hasNodeGps
        ? LatLngPoint(telemetry.gpsLat!, telemetry.gpsLng!)
        : null;
    final userPoint = userLoc.point;

    final (LatLngPoint center, double zoom) = switch ((nodePoint, userPoint)) {
      (final LatLngPoint n, final LatLngPoint u) => TerraGeoMath.fitTwoPoints(
        n,
        u,
        widthPx: 300,
        heightPx: 136,
        maxZoom: 16.5,
      ),
      (final LatLngPoint n, null) => (n, 15.5),
      (null, final LatLngPoint u) => (u, 15.0),
      (null, null) => (TerraGeoMath.defaultSemarangCenter, 13.5),
    };

    final distanceMeters = (nodePoint != null && userPoint != null)
        ? TerraGeoMath.haversineMeters(userPoint, nodePoint)
        : null;
    final directionLabel = (nodePoint != null && userPoint != null)
        ? TerraGeoMath.compassDirectionId(
            TerraGeoMath.bearingDegrees(userPoint, nodePoint),
          )
        : null;

    final badgeText = hasNodeGps
        ? (telemetry.gpsSats != null
              ? 'GPS · ${telemetry.gpsSats} sat'
              : 'GPS Aktif')
        : 'Menunggu GPS';
    final badgeFg = hasNodeGps ? palette.safeText : palette.textMuted;
    final badgeBg = hasNodeGps ? colors.safeSoft : palette.surfaceAlt;

    return DashboardCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 16,
                color: palette.accent,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Lokasi Rangkaian',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.bodyStrong(
                    palette.textPrimary,
                    size: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeText,
                  maxLines: 1,
                  style: TerraTypography.monoLabel(
                    badgeFg,
                    size: 10.5,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Pratinjau Peta Mini (ketuk untuk membuka peta interaktif penuh).
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => unawaited(showTerraLocationMapSheet(context)),
                child: Container(
                  height: 136,
                  decoration: BoxDecoration(
                    border: Border.all(color: palette.line),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      TerraOsmMapCanvas(
                        center: center,
                        zoom: zoom,
                        nodePoint: nodePoint,
                        userPoint: userPoint,
                        nodeStatus: state.condition.status,
                      ),
                      if (!hasNodeGps)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.surface.withValues(alpha: 0.90),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: palette.line),
                            ),
                            child: Text(
                              'Menunggu gps_lat / gps_lng ESP32',
                              style: TerraTypography.caption(
                                palette.textSecondary,
                                size: 10.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Ringkasan 2-kolom Koordinat Node-01 & Posisi Anda.
          Container(
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: palette.line),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _LocationInfoCell(
                      label: 'Rangkaian (Node-01)',
                      value: nodePoint != null
                          ? TerraGeoMath.formatCoordPair(
                              nodePoint.latitude,
                              nodePoint.longitude,
                            )
                          : 'Belum ada GPS',
                      subtext: hasNodeGps
                          ? 'Koordinat real-time ESP32'
                          : 'Menunggu modul GPS',
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: palette.line,
                  ),
                  Expanded(
                    child: _LocationInfoCell(
                      label: distanceMeters != null
                          ? 'Jarak · $directionLabel'
                          : 'Posisi Anda',
                      value: distanceMeters != null
                          ? TerraGeoMath.formatDistance(distanceMeters)
                          : userPoint != null
                          ? TerraGeoMath.formatCoordPair(
                              userPoint.latitude,
                              userPoint.longitude,
                            )
                          : userLoc.status == UserLocationStatus.loading
                          ? 'Memuat...'
                          : 'Belum aktif',
                      subtext: userPoint != null
                          ? (distanceMeters != null
                                ? 'Dari posisi GPS HP Anda'
                                : 'GPS perangkat aktif')
                          : 'Aktifkan izin lokasi HP',
                      highlightValue: distanceMeters != null,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Baris aksi cepat: Buka Peta + Arah Maps / Aktifkan GPS.
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => unawaited(showTerraLocationMapSheet(context)),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    foregroundColor: palette.textPrimary,
                    side: BorderSide(color: palette.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  icon: Icon(
                    Icons.map_outlined,
                    size: 16,
                    color: palette.accent,
                  ),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Buka Peta',
                      maxLines: 1,
                      style: TerraTypography.bodyStrong(
                        palette.textPrimary,
                        size: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: userPoint == null
                    ? OutlinedButton.icon(
                        onPressed: userLoc.status == UserLocationStatus.loading
                            ? null
                            : () => unawaited(
                                ref
                                    .read(userLocationProvider.notifier)
                                    .refresh(requestPermission: true),
                              ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          foregroundColor: palette.accent,
                          side: BorderSide(
                            color: palette.accent.withValues(alpha: 0.45),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        icon: const Icon(Icons.my_location_rounded, size: 16),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Aktifkan GPS',
                            maxLines: 1,
                            style: TerraTypography.bodyStrong(
                              palette.accent,
                              size: 12,
                            ),
                          ),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: nodePoint == null
                            ? () => unawaited(
                                ref
                                    .read(userLocationProvider.notifier)
                                    .refresh(requestPermission: true),
                              )
                            : () => unawaited(
                                ref
                                    .read(userLocationProvider.notifier)
                                    .openMapsToNode(
                                      latitude: nodePoint.latitude,
                                      longitude: nodePoint.longitude,
                                    ),
                              ),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          backgroundColor: palette.ctaBackground,
                          foregroundColor: palette.ctaForeground,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        icon: Icon(
                          nodePoint != null
                              ? Icons.directions_outlined
                              : Icons.refresh_rounded,
                          size: 16,
                        ),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            nodePoint != null ? 'Arah Maps' : 'Perbarui GPS',
                            maxLines: 1,
                            style: TerraTypography.bodyStrong(
                              palette.ctaForeground,
                              size: 12,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocationInfoCell extends StatelessWidget {
  const _LocationInfoCell({
    required this.label,
    required this.value,
    required this.subtext,
    this.highlightValue = false,
  });

  final String label;
  final String value;
  final String subtext;
  final bool highlightValue;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.caption(palette.textMuted, size: 10.5),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TerraTypography.monoBody(
                highlightValue ? palette.accent : palette.textPrimary,
                size: highlightValue ? 15 : 11.5,
                weight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtext,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.caption(palette.textMuted, size: 10),
          ),
        ],
      ),
    );
  }
}
