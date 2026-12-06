import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../about/presentation/about_screen.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../history/presentation/history_screen.dart';
import '../../notifications/providers/notification_providers.dart';
import 'widgets/terra_bottom_nav.dart';

/// Kerangka navigasi utama setelah pengguna masuk.
///
/// [IndexedStack] menjaga Dashboard dan pemantauan notifikasi tetap hidup saat
/// berpindah tab, sehingga timer kesegaran data, grafik tren, dan peringatan
/// status tetap aktif lintas tab.
class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    ref.watch(statusAlertCoordinatorProvider);

    return Scaffold(
      backgroundColor: palette.background,
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(user: widget.user),
          HistoryScreen(user: widget.user),
          AboutScreen(user: widget.user),
        ],
      ),
      bottomNavigationBar: TerraBottomNavigationBar(
        index: _index,
        onChanged: (index) {
          if (index != _index) {
            setState(() => _index = index);
          }
        },
      ),
    );
  }
}
