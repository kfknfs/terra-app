import 'package:flutter/material.dart';

import '../../../../core/widgets/terra_topo_painter.dart';

/// Latar belakang kontur topografi tipis pada area hero layar masuk.
class TerraLoginBackground extends StatelessWidget {
  const TerraLoginBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return const TerraTopoBackground(
      centerAlignment: Alignment(0, -0.05),
      ringCount: 6,
    );
  }
}
