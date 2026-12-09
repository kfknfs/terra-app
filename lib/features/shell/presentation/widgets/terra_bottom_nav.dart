import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';

/// Navigasi bawah monokrom ber-garis atas aktif (`2 px`) dengan label tab
/// konsisten: Dashboard, Riwayat, Asisten, dan Tentang.
class TerraBottomNavigationBar extends StatelessWidget {
  const TerraBottomNavigationBar({
    super.key,
    required this.index,
    required this.onChanged,
    this.showAboutBadge = false,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final bool showAboutBadge;

  static const _items = [
    _NavItem(
      label: 'Dashboard',
      icon: Icons.sensors_outlined,
      activeIcon: Icons.sensors_rounded,
    ),
    _NavItem(
      label: 'Riwayat',
      icon: Icons.timeline_outlined,
      activeIcon: Icons.timeline_rounded,
    ),
    _NavItem(
      label: 'Asisten',
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
    ),
    _NavItem(
      label: 'Tentang',
      icon: Icons.tune_outlined,
      activeIcon: Icons.tune_rounded,
    ),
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
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: _items[i],
                    selected: i == index,
                    showBadge: i == 3 && showAboutBadge,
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
    required this.showBadge,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final bool showBadge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final color = selected ? palette.textPrimary : colors.navInactive;
    final duration = TerraMotion.duration(context, TerraMotion.tab);

    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      child: TerraTapScale(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: duration,
                    curve: TerraMotion.curveOut,
                    width: selected ? 28 : 0,
                    height: 2.2,
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: palette.textPrimary,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  SizedBox(
                    height: 24,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Icon(
                          selected ? item.activeIcon : item.icon,
                          size: 21,
                          color: color,
                        ),
                        if (showBadge)
                          Positioned(
                            top: -2,
                            right: -7,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: palette.warning,
                                border: Border.all(
                                  color: colors.navSurface,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerraTypography.caption(
                      color,
                      size: 11,
                      height: 1.0,
                    ).copyWith(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}
