import 'package:flutter/material.dart';

import '../../../../core/theme/terra_palette.dart';

/// Navigasi bawah Dashboard, Riwayat, Asisten, dan Tentang.
class TerraBottomNavigationBar extends StatelessWidget {
  const TerraBottomNavigationBar({
    super.key,
    required this.index,
    required this.onChanged,
  });

  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    _NavItem(label: 'Dashboard', icon: Icons.grid_view_rounded),
    _NavItem(label: 'Riwayat', icon: Icons.schedule_rounded),
    _NavItem(label: 'Asisten', icon: Icons.forum_outlined),
    _NavItem(label: 'Tentang', icon: Icons.info_outline_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.navSurface,
        border: Border(top: BorderSide(color: colors.navBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: _items[i],
                    selected: i == index,
                    onTap: () => onChanged(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final color = selected ? palette.accent : colors.navInactive;

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                width: 54,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? colors.navActiveSurface : null,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(item.icon, size: 21, color: color),
              ),
              const SizedBox(height: 4),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
