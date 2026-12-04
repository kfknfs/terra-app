import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../data/repositories/mock_reading_repository.dart';
import '../../providers/dashboard_providers.dart';

/// Panel pemilih skenario data tiruan khusus build debug mode mock.
///
/// Diletakkan rapi di bagian bawah layar dalam satu baris 4 tombol agar
/// komposisi atas Dashboard tetap identik dengan frame Figma, dan tidak pernah
/// tampil pada mode Firebase atau build rilis.
class MockScenarioBar extends ConsumerWidget {
  const MockScenarioBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final active = ref.watch(mockScenarioProvider);
    final isDark = palette.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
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
          Row(
            children: [
              for (int i = 0; i < MockScenario.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _ScenarioPill(
                    label: MockScenario.values[i].label,
                    selected: active == MockScenario.values[i],
                    isDark: isDark,
                    onTap: () => ref
                        .read(mockScenarioProvider.notifier)
                        .select(MockScenario.values[i]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ScenarioPill extends StatelessWidget {
  const _ScenarioPill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Material(
      color: selected
          ? palette.accent.withValues(alpha: isDark ? 0.24 : 0.16)
          : palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: selected ? palette.accent : palette.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 36,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: selected ? palette.accent : palette.textSecondary,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
