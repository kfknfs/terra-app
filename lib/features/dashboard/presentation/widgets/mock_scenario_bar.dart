import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../data/repositories/mock_reading_repository.dart';
import '../../providers/dashboard_providers.dart';

/// Panel pemilih skenario data tiruan khusus build debug mode mock.
///
/// Tidak pernah ditampilkan pada mode Firebase atau build rilis.
class MockScenarioBar extends ConsumerWidget {
  const MockScenarioBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final active = ref.watch(mockScenarioProvider);
    final isDark = palette.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.science_outlined, size: 15, color: palette.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Panel Skenario Mock (Debug)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final scenario in MockScenario.values)
                ChoiceChip(
                  label: Text(scenario.label),
                  selected: active == scenario,
                  onSelected: (_) {
                    ref.read(mockScenarioProvider.notifier).select(scenario);
                  },
                  selectedColor: palette.accent.withValues(
                    alpha: isDark ? 0.24 : 0.16,
                  ),
                  backgroundColor: palette.surface,
                  side: BorderSide(
                    color: active == scenario ? palette.accent : palette.line,
                  ),
                  labelStyle: TextStyle(
                    color: active == scenario
                        ? palette.accent
                        : palette.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
