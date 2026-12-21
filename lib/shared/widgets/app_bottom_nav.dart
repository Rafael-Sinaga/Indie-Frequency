import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/motion/app_motion.dart';
import '../../app/theme/app_colors.dart';
import 'in_app_mini_player_bar.dart';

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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final expanded = constraints.maxWidth >= 680;
      return Scaffold(
        extendBody: true,
        backgroundColor: AppColors.homeBackground,
        body: expanded
            ? Row(
                children: [
                  SafeArea(
                    right: false,
                    child: SizedBox(
                      width: 92,
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          for (var index = 0; index < _items.length; index++)
                            _destination(index, vertical: true),
                        ],
                      ),
                    ),
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(child: navigationShell),
                        const InAppMiniPlayerBar(),
                      ],
                    ),
                  ),
                ],
              )
            : navigationShell,
        bottomNavigationBar: expanded
            ? null
            : SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const InAppMiniPlayerBar(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Container(
                        height: 66,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.border),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x1817171D),
                              blurRadius: 22,
                              offset: Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: Row(
                            children: [
                              for (
                                var index = 0;
                                index < _items.length;
                                index++
                              )
                                Expanded(child: _destination(index)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      );
    },
  );

  Widget _destination(int index, {bool vertical = false}) {
    final item = _items[index];
    final selected = index == navigationShell.currentIndex;
    final foreground = selected ? AppColors.primary : AppColors.secondaryText;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: item.label,
      child: AppPressScale(
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          ),
          child: SizedBox(
            height: vertical ? 72 : 54,
            child: Center(
              child: AnimatedContainer(
                duration: AppMotion.stateDuration,
                curve: AppMotion.easeOut,
                padding: EdgeInsets.symmetric(
                  horizontal: vertical ? 10 : 8,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFFF3DDE0)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    item.icon != null
                        ? SvgPicture.asset(
                            item.icon!,
                            width: 20,
                            height: 20,
                            colorFilter: ColorFilter.mode(
                              foreground,
                              BlendMode.srcIn,
                            ),
                          )
                        : Icon(item.materialIcon, size: 21, color: foreground),
                    const SizedBox(height: 3),
                    Text(
                      item.label.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.spaceGrotesk(
                        fontSize: 9,
                        height: 1.1,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        letterSpacing: .3,
                        color: foreground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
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
