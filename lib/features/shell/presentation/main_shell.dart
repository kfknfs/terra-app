import 'package:flutter/material.dart';

import '../../../core/theme/terra_palette.dart';
import '../../about/presentation/about_screen.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/presentation/dashboard_screen.dart';
import '../../history/presentation/history_placeholder.dart';
import 'widgets/terra_bottom_nav.dart';

/// Kerangka navigasi utama setelah pengguna masuk.
///
/// [IndexedStack] menjaga Dashboard tetap hidup saat berpindah tab, sehingga
/// timer kesegaran data dan grafik tren tidak dimulai ulang.
class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.user});

  final AppUser user;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Scaffold(
      backgroundColor: palette.background,
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(user: widget.user),
          HistoryPlaceholder(user: widget.user),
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
