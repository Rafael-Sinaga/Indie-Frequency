import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/motion/app_motion.dart';
import '../../app/theme/app_colors.dart';

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  static const _items = <_NavigationItem>[
    _NavigationItem(label: 'Beranda', icon: 'assets/icons/nav-home.svg'),
    _NavigationItem(label: 'Komunitas', materialIcon: Icons.groups_2_outlined),
    _NavigationItem(label: 'Jelajah', icon: 'assets/icons/nav-discover.svg'),
    _NavigationItem(label: 'Konser', icon: 'assets/icons/nav-concerts.svg'),
    _NavigationItem(label: 'Profil', icon: 'assets/icons/nav-profile.svg'),
  ];

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.only(
      topLeft: const Radius.circular(36),
      topRight: const Radius.circular(36),
      bottomLeft: const Radius.circular(14),
      bottomRight: const Radius.circular(14),
    );

    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: navigationShell,
      bottomNavigationBar: Container(
        height: 74,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.homeSurface,
          borderRadius: borderRadius,
          border: const Border(top: BorderSide(color: AppColors.homeBorder)),
        ),
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Row(
              children: List.generate(_items.length, (index) {
                final item = _items[index];
                final selected = index == navigationShell.currentIndex;

                return Expanded(
                  child: Semantics(
                    container: true,
                    button: true,
                    selected: selected,
                    label: item.label,
                    child: AppPressScale(
                      child: InkWell(
                        onTap: () {
                          navigationShell.goBranch(
                            index,
                            initialLocation:
                                index == navigationShell.currentIndex,
                          );
                        },
                        child: SizedBox(
                          height: 74,
                          child: Stack(
                            alignment: Alignment.topCenter,
                            children: [
                              Positioned(
                                top: 8,
                                child: AnimatedContainer(
                                  duration: AppMotion.stateDuration,
                                  curve: AppMotion.easeOut,
                                  width: 56,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? AppColors.homeAccent.withValues(
                                            alpha: 0.10,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                child: TweenAnimationBuilder<Color?>(
                                  tween: ColorTween(
                                    end: selected
                                        ? AppColors.primary
                                        : AppColors.homeSecondaryText,
                                  ),
                                  duration: AppMotion.stateDuration,
                                  curve: AppMotion.easeOut,
                                  builder: (context, color, child) =>
                                      item.icon != null
                                      ? SvgPicture.asset(
                                          item.icon!,
                                          colorFilter: ColorFilter.mode(
                                            color ??
                                                AppColors.homeSecondaryText,
                                            BlendMode.srcIn,
                                          ),
                                        )
                                      : Icon(
                                          item.materialIcon,
                                          size: 23,
                                          color:
                                              color ??
                                              AppColors.homeSecondaryText,
                                        ),
                                ),
                              ),
                              Positioned(
                                top: 36,
                                child: AnimatedDefaultTextStyle(
                                  duration: AppMotion.stateDuration,
                                  curve: AppMotion.easeOut,
                                  style: GoogleFonts.spaceGrotesk(
                                    fontSize: 11,
                                    height: 14 / 11,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: selected
                                        ? AppColors.homePrimaryText
                                        : AppColors.homeSecondaryText,
                                  ),
                                  child: Text(
                                    item.label.toUpperCase(),
                                    maxLines: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem {
  const _NavigationItem({required this.label, this.icon, this.materialIcon});

  final String label;
  final String? icon;
  final IconData? materialIcon;
}
