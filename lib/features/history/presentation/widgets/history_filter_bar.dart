import 'package:flutter/material.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../dashboard/domain/terra_status.dart';
import '../../domain/history_filter.dart';

/// Barisan tombol filter status (Semua, Aman, Waspada, Bahaya) pada Riwayat.
class HistoryFilterBar extends StatelessWidget {
  const HistoryFilterBar({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final HistoryFilter selected;
  final ValueChanged<HistoryFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < HistoryFilter.values.length; i++) ...[
            if (i > 0) const SizedBox(width: 7),
            _FilterChipButton(
              filter: HistoryFilter.values[i],
              selected: HistoryFilter.values[i] == selected,
              onTap: () => onSelected(HistoryFilter.values[i]),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.filter,
    required this.selected,
    required this.onTap,
  });

  final HistoryFilter filter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final dotColor = _dotColor(palette, filter.status);

    final Color backgroundColor;
    final Color borderColor;
    final Color textColor;

    if (selected) {
      if (filter.status == null) {
        backgroundColor = colors.retryButton;
        borderColor = colors.retryButton;
        textColor = colors.retryButtonText;
      } else {
        backgroundColor = _softColor(palette, filter.status!);
        borderColor = dotColor!;
        textColor = _textColor(palette, filter.status!);
      }
    } else {
      backgroundColor = colors.chipSurface;
      borderColor = colors.chipBorder;
      textColor = palette.textSecondary;
    }

    return Semantics(
      button: true,
      selected: selected,
      label: 'Filter ${filter.label}',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: AnimatedContainer(
            duration: TerraMotion.duration(context, TerraMotion.fast),
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: borderColor,
                width: selected && filter.status != null ? 1.2 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 6.5,
                    height: 6.5,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dotColor,
                    ),
                  ),
                  const SizedBox(width: 5.5),
                ],
                Text(
                  filter.label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Color? _dotColor(TerraPalette palette, TerraStatus? status) {
    return switch (status) {
      TerraStatus.aman => palette.safe,
      TerraStatus.waspada => palette.warning,
      TerraStatus.bahaya => palette.danger,
      null => null,
    };
  }

  Color _softColor(TerraPalette palette, TerraStatus status) {
    return switch (status) {
      TerraStatus.aman => palette.dashboard.safeSoft,
      TerraStatus.waspada => palette.dashboard.warningSoft,
      TerraStatus.bahaya => palette.dashboard.dangerSoft,
    };
  }

  Color _textColor(TerraPalette palette, TerraStatus status) {
    return switch (status) {
      TerraStatus.aman => palette.safeText,
      TerraStatus.waspada => palette.warningText,
      TerraStatus.bahaya => palette.dangerText,
    };
  }
}
