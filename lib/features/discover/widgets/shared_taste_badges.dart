import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';

class SharedTasteBadges extends StatelessWidget {
  const SharedTasteBadges({
    required this.labels,
    this.horizontalScroll = false,
    super.key,
  });

  final List<String> labels;
  final bool horizontalScroll;

  @override
  Widget build(BuildContext context) {
    if (labels.isEmpty) return const SizedBox.shrink();
    final badges = labels.map(_badge).toList(growable: false);
    if (horizontalScroll) {
      return SizedBox(
        height: 26,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: badges),
        ),
      );
    }
    return Wrap(spacing: 7, runSpacing: 7, children: badges);
  }

  Widget _badge(String label) => Container(
    key: ValueKey('shared-taste-badge-$label'),
    margin: horizontalScroll ? const EdgeInsets.only(right: 6) : null,
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFF3DDE0),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: AppColors.crimson,
        fontSize: 10,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
