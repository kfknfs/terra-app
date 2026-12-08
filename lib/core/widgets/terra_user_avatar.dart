import 'package:flutter/material.dart';

import '../motion/terra_motion.dart';
import '../theme/terra_palette.dart';
import '../utils/number_format.dart';
import '../../features/auth/domain/app_user.dart';

/// Avatar lingkaran pengguna dengan foto profil Google dan cadangan inisial.
class TerraUserAvatar extends StatelessWidget {
  const TerraUserAvatar({
    super.key,
    required this.user,
    this.size = 36,
    this.onTap,
    this.tooltip,
  });

  final AppUser user;
  final double size;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final name = user.namaTampilan;
    final isDark = palette.brightness == Brightness.dark;
    final photoOutline = isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.10);

    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.avatarSurface,
        border: Border.all(color: colors.avatarBorder, width: 1.2),
      ),
      child: Text(
        formatInitial(name),
        style: TextStyle(
          fontSize: size * 0.39,
          height: 1,
          fontWeight: FontWeight.w700,
          color: colors.avatarText,
        ),
      ),
    );

    final Widget avatarVisual;
    if (user.hasPhotoUrl) {
      avatarVisual = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.avatarSurface,
          border: Border.all(color: photoOutline, width: 1),
        ),
        child: ClipOval(
          child: Image.network(
            user.photoUrl!.trim(),
            width: size,
            height: size,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, _, _) => fallback,
          ),
        ),
      );
    } else {
      avatarVisual = fallback;
    }

    final Widget interactive;
    if (onTap != null) {
      interactive = TerraTapScale(
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: avatarVisual,
          ),
        ),
      );
    } else {
      interactive = avatarVisual;
    }

    return Tooltip(
      message: tooltip ?? name,
      child: Semantics(
        button: onTap != null,
        image: !user.hasPhotoUrl ? true : onTap == null,
        label: onTap != null ? 'Profil $name, buka Tentang' : 'Pengguna $name',
        child: interactive,
      ),
    );
  }
}
