import 'package:flutter/material.dart';

import '../../../core/theme/terra_palette.dart';
import '../../auth/domain/app_user.dart';

/// Pengganti sementara layar Dashboard sampai Fase 2 dikerjakan.
class DashboardPlaceholder extends StatelessWidget {
  const DashboardPlaceholder({super.key, required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'TERRA',
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tracking Earth Risk & Real-time Alert',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 40),
                Icon(Icons.dashboard_outlined, size: 44, color: palette.accent),
                const SizedBox(height: 16),
                Text(
                  'Dashboard',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Halo, ${user.namaTampilan}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (user.email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    user.email,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: palette.textMuted, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  'Dashboard lengkap akan tersedia pada tahap berikutnya.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
