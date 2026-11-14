import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// A theme-aware shimmer block for content that is genuinely loading.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
  });

  final double? width;
  final double height;
  final double borderRadius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1350),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _shimmer.stop();
      _shimmer.value = .5;
    } else if (!_shimmer.isAnimating) {
      _shimmer.repeat();
    }
  }

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _shimmer,
      builder: (context, child) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment(-1.5 + 3 * _shimmer.value, 0),
            end: Alignment(-.5 + 3 * _shimmer.value, 0),
            colors: const [
              AppColors.homeSurface,
              AppColors.homeRaisedSurface,
              AppColors.homeSurface,
            ],
          ),
        ),
      ),
    );
  }
}

/// Card placeholder with fixed geometry to avoid feed layout jumps.
class AppSkeletonCard extends StatelessWidget {
  const AppSkeletonCard({super.key, this.imageHeight = 112});

  final double imageHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.homeSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.homeBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppSkeleton(height: imageHeight, borderRadius: 10),
          const SizedBox(height: 12),
          const AppSkeleton(width: 124, height: 15, borderRadius: 6),
          const SizedBox(height: 8),
          const AppSkeleton(width: 84, height: 12, borderRadius: 6),
        ],
      ),
    );
  }
}

/// List placeholder whose row geometry can be reused by loading feeds.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({super.key, this.itemCount = 3});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < itemCount; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          Row(
            children: [
              const AppSkeleton(width: 44, height: 44, borderRadius: 22),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeleton(width: 150, height: 13, borderRadius: 6),
                    SizedBox(height: 8),
                    AppSkeleton(width: 100, height: 11, borderRadius: 6),
                  ],
                ),
              ),
              const AppSkeleton(width: 22, height: 22, borderRadius: 11),
            ],
          ),
        ],
      ],
    );
  }
}
