import 'package:flutter/material.dart';

import '../../app/motion/app_motion.dart';
import '../../app/theme/app_colors.dart';

/// Keeps image geometry stable while a local/network ImageProvider resolves.
class AppLoadingImage extends StatelessWidget {
  const AppLoadingImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.width,
    this.height,
    this.semanticLabel,
  });

  final String path;
  final BoxFit fit;
  final AlignmentGeometry alignment;
  final double? width;
  final double? height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      path,
      fit: fit,
      alignment: alignment,
      width: width,
      height: height,
      semanticLabel: semanticLabel,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (wasSynchronouslyLoaded) return child;
        return AnimatedSwitcher(
          duration: AppMotion.stateDuration,
          switchInCurve: AppMotion.easeOut,
          child: frame == null
              ? SizedBox(
                  key: const ValueKey('image-placeholder'),
                  width: width,
                  height: height,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.homeSurface,
                          AppColors.homeRaisedSurface,
                        ],
                      ),
                    ),
                  ),
                )
              : KeyedSubtree(key: const ValueKey('image-loaded'), child: child),
        );
      },
      errorBuilder: (context, error, stackTrace) => SizedBox(
        width: width,
        height: height,
        child: const ColoredBox(color: AppColors.homeSurface),
      ),
    );
  }
}
