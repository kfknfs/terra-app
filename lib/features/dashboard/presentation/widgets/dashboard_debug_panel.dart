import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../domain/mock_scenario.dart';
import '../../providers/dashboard_providers.dart';
import 'dashboard_card.dart';

/// Pemilih skenario data tiruan. Hanya dipasang saat `kDebugMode` dan mock.
class DashboardDebugPanel extends ConsumerWidget {
  const DashboardDebugPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final selected = ref.watch(mockScenarioProvider);

    return DashboardCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, size: 16, color: palette.textMuted),
              const SizedBox(width: 7),
              Text(
                'Skenario data mock',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: palette.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              for (final scenario in MockScenario.values)
                _ScenarioChip(
                  label: scenario.label,
                  selected: scenario == selected,
                  onTap: () =>
                      ref.read(mockScenarioProvider.notifier).select(scenario),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScenarioChip extends StatelessWidget {
  const _ScenarioChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final accent = palette.accent;

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.16)
                : palette.dashboard.chipSurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.55)
                  : palette.dashboard.chipBorder,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              height: 1,
              fontWeight: FontWeight.w600,
              color: selected ? accent : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
