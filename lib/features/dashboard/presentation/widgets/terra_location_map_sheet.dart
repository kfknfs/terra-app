import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../domain/dashboard_condition.dart';
import '../../domain/terra_geo_math.dart';
import '../../providers/dashboard_providers.dart';
import '../../providers/location_providers.dart';
import 'terra_osm_map_canvas.dart';

/// Membuka modal peta interaktif OpenStreetMap penuh untuk memantau posisi
/// real-time Rangkaian (Node-01) dan posisi GPS pengguna.
Future<void> showTerraLocationMapSheet(BuildContext context) {
  final palette = TerraPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const TerraLocationMapSheet(),
  );
}

class TerraLocationMapSheet extends ConsumerStatefulWidget {
  const TerraLocationMapSheet({super.key});

  @override
  ConsumerState<TerraLocationMapSheet> createState() =>
      _TerraLocationMapSheetState();
}

class _TerraLocationMapSheetState extends ConsumerState<TerraLocationMapSheet> {
  LatLngPoint _center = TerraGeoMath.defaultSemarangCenter;
  double _zoom = 15.5;
  bool _initializedCamera = false;

  void _syncInitialCamera(LatLngPoint? nodePoint, LatLngPoint? userPoint) {
    if (_initializedCamera) {
      return;
    }
    _initializedCamera = true;
    if (nodePoint != null && userPoint != null) {
      final (c, z) = TerraGeoMath.fitTwoPoints(
        nodePoint,
        userPoint,
        widthPx: 320,
        heightPx: 300,
      );
      _center = c;
      _zoom = z;
    } else if (nodePoint != null) {
      _center = nodePoint;
      _zoom = 16.0;
    } else if (userPoint != null) {
      _center = userPoint;
      _zoom = 15.5;
    }
  }

  void _focusOn(LatLngPoint target, {double zoom = 16.0}) {
    setState(() {
      _center = target;
      _zoom = zoom;
    });
  }

  void _fitAll(LatLngPoint? nodePoint, LatLngPoint? userPoint) {
    if (nodePoint != null && userPoint != null) {
      final (c, z) = TerraGeoMath.fitTwoPoints(
        nodePoint,
        userPoint,
        widthPx: 320,
        heightPx: 300,
      );
      setState(() {
        _center = c;
        _zoom = z;
      });
    } else if (nodePoint != null) {
      _focusOn(nodePoint, zoom: 16.0);
    } else if (userPoint != null) {
      _focusOn(userPoint, zoom: 15.5);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final viewState = ref.watch(dashboardViewModelProvider);
    final userLoc = ref.watch(userLocationProvider);
    final telemetry = viewState.telemetry;
    final nodePoint = telemetry != null && telemetry.hasValidGps
        ? LatLngPoint(telemetry.gpsLat!, telemetry.gpsLng!)
        : null;
    final userPoint = userLoc.point;

    _syncInitialCamera(nodePoint, userPoint);

    final distanceMeters = (nodePoint != null && userPoint != null)
        ? TerraGeoMath.haversineMeters(userPoint, nodePoint)
        : null;
    final bearingLabel = (nodePoint != null && userPoint != null)
        ? TerraGeoMath.compassDirectionId(
            TerraGeoMath.bearingDegrees(userPoint, nodePoint),
          )
        : null;

    final statusColor = switch (viewState.condition) {
      DashboardCondition.bahaya => palette.dangerText,
      DashboardCondition.waspada => palette.warningText,
      DashboardCondition.aman => palette.safeText,
      _ => palette.textMuted,
    };
    final statusBg = switch (viewState.condition) {
      DashboardCondition.bahaya => colors.dangerSoft,
      DashboardCondition.waspada => colors.warningSoft,
      DashboardCondition.aman => colors.safeSoft,
      _ => palette.surfaceAlt,
    };

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.88,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 10, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Peta Lokasi Rangkaian',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TerraTypography.title(
                                  palette.textPrimary,
                                  size: 16.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                viewState.condition.status?.label ?? 'MENUNGGU',
                                style: TerraTypography.monoLabel(
                                  statusColor,
                                  size: 10,
                                  weight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nodePoint != null
                              ? 'GPS ESP32 aktif${telemetry?.gpsSats != null ? ' · ${telemetry!.gpsSats} satelit' : ''}'
                              : 'Menunggu koordinat gps_lat & gps_lng dari ESP32',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TerraTypography.caption(
                            palette.textMuted,
                            size: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Tutup',
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: palette.textMuted,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: palette.line),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Viewport Peta Interaktif OpenStreetMap.
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        height: 290,
                        decoration: BoxDecoration(
                          border: Border.all(color: palette.line),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            TerraOsmMapCanvas(
                              center: _center,
                              zoom: _zoom,
                              nodePoint: nodePoint,
                              userPoint: userPoint,
                              nodeStatus: viewState.condition.status,
                              interactive: true,
                              onCameraChanged: (c, z) => setState(() {
                                _center = c;
                                _zoom = z;
                              }),
                            ),
                            // Kontrol Zoom +/-.
                            Positioned(
                              right: 8,
                              top: 8,
                              child: Column(
                                children: [
                                  _MapZoomButton(
                                    icon: Icons.add_rounded,
                                    tooltip: 'Perbesar peta',
                                    onTap: () => setState(
                                      () => _zoom = (_zoom + 1.0).clamp(5, 18),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  _MapZoomButton(
                                    icon: Icons.remove_rounded,
                                    tooltip: 'Perkecil peta',
                                    onTap: () => setState(
                                      () => _zoom = (_zoom - 1.0).clamp(5, 18),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Fokus cepat kamera peta.
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        if (nodePoint != null)
                          _FocusChip(
                            icon: Icons.sensors_rounded,
                            label: 'Node-01',
                            onTap: () => _focusOn(nodePoint),
                          ),
                        if (userPoint != null)
                          _FocusChip(
                            icon: Icons.my_location_rounded,
                            label: 'Posisi Saya',
                            onTap: () => _focusOn(userPoint),
                          ),
                        if (nodePoint != null && userPoint != null)
                          _FocusChip(
                            icon: Icons.fit_screen_rounded,
                            label: 'Muat Semua',
                            onTap: () => _fitAll(nodePoint, userPoint),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // Ringkasan Koordinat & Jarak.
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: palette.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.line),
                      ),
                      child: Column(
                        children: [
                          _CoordSummaryRow(
                            icon: Icons.router_outlined,
                            iconColor: statusColor,
                            label: 'Rangkaian (Node-01)',
                            value: nodePoint != null
                                ? TerraGeoMath.formatCoordPair(
                                    nodePoint.latitude,
                                    nodePoint.longitude,
                                  )
                                : 'Menunggu GPS ESP32',
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Divider(
                              height: 1,
                              thickness: 1,
                              color: palette.line,
                            ),
                          ),
                          _CoordSummaryRow(
                            icon: Icons.my_location_rounded,
                            iconColor: palette.accent,
                            label: 'Posisi Anda',
                            value: userPoint != null
                                ? TerraGeoMath.formatCoordPair(
                                    userPoint.latitude,
                                    userPoint.longitude,
                                  )
                                : userLoc.status == UserLocationStatus.loading
                                ? 'Membaca GPS perangkat...'
                                : 'GPS perangkat belum aktif',
                          ),
                          if (distanceMeters != null &&
                              bearingLabel != null) ...[
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Divider(
                                height: 1,
                                thickness: 1,
                                color: palette.line,
                              ),
                            ),
                            _CoordSummaryRow(
                              icon: Icons.straighten_rounded,
                              iconColor: palette.textSecondary,
                              label: 'Jarak ke Rangkaian',
                              value:
                                  '${TerraGeoMath.formatDistance(distanceMeters)} · $bearingLabel',
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: palette.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: userLoc.status == UserLocationStatus.loading
                          ? null
                          : () => unawaited(
                              ref
                                  .read(userLocationProvider.notifier)
                                  .refresh(requestPermission: true),
                            ),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        foregroundColor: palette.textPrimary,
                        side: BorderSide(color: palette.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.my_location_rounded, size: 17),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          userPoint != null ? 'Perbarui GPS' : 'Aktifkan GPS',
                          maxLines: 1,
                          style: TerraTypography.bodyStrong(
                            palette.textPrimary,
                            size: 12.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: nodePoint == null
                          ? null
                          : () => unawaited(
                              ref
                                  .read(userLocationProvider.notifier)
                                  .openMapsToNode(
                                    latitude: nodePoint.latitude,
                                    longitude: nodePoint.longitude,
                                  ),
                            ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 46),
                        backgroundColor: palette.ctaBackground,
                        foregroundColor: palette.ctaForeground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.directions_outlined, size: 17),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Google Maps',
                          maxLines: 1,
                          style: TerraTypography.bodyStrong(
                            palette.ctaForeground,
                            size: 12.5,
                          ),
                        ),
                      ),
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

class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Material(
      color: palette.surface.withValues(alpha: 0.92),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(9),
        side: BorderSide(color: palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        icon: Icon(icon, size: 18, color: palette.textPrimary),
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

class _FocusChip extends StatelessWidget {
  const _FocusChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Material(
      color: palette.surfaceAlt,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: palette.accent),
              const SizedBox(width: 5),
              Text(
                label,
                style: TerraTypography.caption(
                  palette.textPrimary,
                  size: 11.5,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CoordSummaryRow extends StatelessWidget {
  const _CoordSummaryRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TerraTypography.caption(palette.textMuted, size: 11),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TerraTypography.monoBody(
                  palette.textPrimary,
                  size: 12,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
