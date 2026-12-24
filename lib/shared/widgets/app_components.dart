import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_decorations.dart';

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
    decoration: AppDecorations.glossyCard(radius: radius, elevated: elevated)
        .copyWith(
          border: border
              ? Border.all(color: AppColors.border)
              : AppDecorations.glossyCard(radius: radius).border,
        ),
    child: child,
  );
}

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
    backgroundColor: AppColors.elevated,
    selectedColor: AppColors.primary,
    elevation: 2,
    pressElevation: 3,
    shape: const StadiumBorder(),
    side: BorderSide(
      color: selected ? const Color(0x80FFF8F5) : const Color(0xD9FFFFFF),
      width: 1,
    ),
    labelStyle: TextStyle(
      color: selected ? AppColors.primaryText : AppColors.secondaryText,
    ),
  );
}
