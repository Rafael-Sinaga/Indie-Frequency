import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';

/// Shared surface for editorial cards and grouped content.
class AppSurfaceCard extends StatelessWidget {
  const AppSurfaceCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.elevated = false,
    this.radius = AppRadii.large,
    this.border = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool elevated;
  final double radius;
  final bool border;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: elevated ? AppColors.elevated : AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: border ? Border.all(color: AppColors.border) : null,
    ),
    child: child,
  );
}

/// Consistent circular image treatment with a quiet fallback.
class AppAvatar extends StatelessWidget {
  const AppAvatar({required this.assetPath, required this.size, super.key});

  final String? assetPath;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    child: CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.elevated,
      backgroundImage: assetPath == null ? null : AssetImage(assetPath!),
      child: assetPath == null
          ? Icon(
              Icons.person_outline,
              size: size * .56,
              color: AppColors.secondaryText,
            )
          : null,
    ),
  );
}

/// Reusable selected/unselected filter chip using the V2 semantic palette.
class AppFilterChip extends StatelessWidget {
  const AppFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    showCheckmark: false,
    side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
    labelStyle: TextStyle(
      color: selected ? AppColors.primaryText : AppColors.secondaryText,
    ),
  );
}
