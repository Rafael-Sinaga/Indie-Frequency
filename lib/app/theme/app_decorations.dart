import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppDecorations {
  static const pearlSurface = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xF2FFFFFF), Color(0xFFF6EFEA)],
  );

  static const metallicCrimson = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    stops: [0, .48, 1],
    colors: [Color(0xFFE5949E), AppColors.red600, AppColors.red900],
  );

  static const frostedPearl = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xEFFFFDFC), Color(0xDFF4E9E2)],
  );

  static const softLayeredShadows = <BoxShadow>[
    BoxShadow(
      color: Color(0x241F1311),
      blurRadius: 20,
      spreadRadius: -2,
      offset: Offset(0, 10),
    ),
    BoxShadow(
      color: Color(0x181F1311),
      blurRadius: 8,
      spreadRadius: -1,
      offset: Offset(0, 4),
    ),
  ];

  static const glossyChipShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x221F1311),
      blurRadius: 6,
      spreadRadius: -2,
      offset: Offset(0, 3),
    ),
  ];

  static const glossyCompactCardShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x1E1F1311),
      blurRadius: 10,
      spreadRadius: -3,
      offset: Offset(0, 6),
    ),
  ];

  static BoxDecoration glossyCompactCard({double radius = 16}) =>
      glossyCard(radius: radius).copyWith(boxShadow: glossyCompactCardShadow);

  static const glossyTrackTileShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x1A1F1311),
      blurRadius: 10,
      spreadRadius: -2,
      offset: Offset(0, 4),
    ),
  ];

  static const glossyConcertCardShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x221F1311),
      blurRadius: 16,
      spreadRadius: -3,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x141F1311),
      blurRadius: 6,
      spreadRadius: -1,
      offset: Offset(0, 3),
    ),
  ];

  static const metallicButtonShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x267D1B26),
      blurRadius: 12,
      spreadRadius: -2,
      offset: Offset(0, 6),
    ),
    BoxShadow(
      color: Color(0x167D1B26),
      blurRadius: 6,
      spreadRadius: -1,
      offset: Offset(0, 3),
    ),
  ];

  static const glossyActionShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x181F1311),
      blurRadius: 8,
      spreadRadius: -2,
      offset: Offset(0, 3),
    ),
  ];

  static BoxDecoration glossyTrackTile({double radius = 14}) => BoxDecoration(
    gradient: pearlSurface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: const Color(0xD9FFFFFF), width: 1),
    boxShadow: glossyTrackTileShadow,
  );

  static BoxDecoration glossyConcertCard({double radius = 20}) =>
      glossyCard(radius: radius).copyWith(boxShadow: glossyConcertCardShadow);

  static BoxDecoration glossyCalendarDay({bool selected = false}) =>
      BoxDecoration(
        shape: BoxShape.circle,
        gradient: selected ? metallicCrimson : frostedPearl,
        border: Border.all(
          color: selected ? const Color(0x80FFF8F5) : const Color(0xBFFFFFFF),
        ),
        boxShadow: selected ? metallicButtonShadow : glossyActionShadow,
      );

  static BoxDecoration glossyCard({double radius = 18, bool elevated = true}) =>
      BoxDecoration(
        gradient: pearlSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xD9FFFFFF), width: 1),
        boxShadow: elevated ? softLayeredShadows : const [],
      );

  static BoxDecoration glossyChipActive({double radius = 999}) =>
      metallicButton(radius: radius).copyWith(boxShadow: glossyChipShadow);

  static BoxDecoration glossyChipInactive({double radius = 999}) =>
      glossyCard(radius: radius).copyWith(boxShadow: glossyChipShadow);

  static BoxDecoration glossySegmentedTrack({double radius = 999}) =>
      BoxDecoration(
        gradient: frostedPearl,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xBFFFFFFF)),
        boxShadow: softLayeredShadows,
      );

  static BoxDecoration glossySegmentedPill({double radius = 999}) =>
      glossyChipActive(radius: radius);

  static BoxDecoration glossySecondaryButton({double radius = 999}) =>
      BoxDecoration(
        gradient: pearlSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0x70B96C78)),
        boxShadow: glossyActionShadow,
      );

  static BoxDecoration glossyNavBar() => glossySegmentedTrack();

  static BoxDecoration glossyNavActivePill() => glossySegmentedPill();

  static Widget secondaryButtonBackground(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => DecoratedBox(
    decoration: glossySecondaryButton(),
    child: child ?? const SizedBox.shrink(),
  );

  static Widget secondaryIconButtonBackground(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => DecoratedBox(
    decoration: glossySecondaryButton(),
    child: child ?? const SizedBox.shrink(),
  );

  static Widget metallicIconButtonBackground(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => DecoratedBox(
    decoration: states.contains(WidgetState.disabled)
        ? BoxDecoration(
            color: AppColors.homeRaisedSurface,
            borderRadius: BorderRadius.circular(999),
          )
        : metallicButton(),
    child: child ?? const SizedBox.shrink(),
  );

  static BoxDecoration metallicButton({double radius = 999}) => BoxDecoration(
    gradient: metallicCrimson,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: const Color(0x80FFF8F5), width: .8),
    boxShadow: metallicButtonShadow,
  );

  static Widget filledButtonBackground(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) {
    final disabled = states.contains(WidgetState.disabled);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: disabled ? AppColors.elevated : null,
        gradient: disabled ? null : metallicCrimson,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: disabled ? AppColors.border : const Color(0x70FFF8F5),
          width: .8,
        ),
        boxShadow: disabled ? const [] : metallicButtonShadow,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!disabled)
            Positioned.fill(
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.center,
                    colors: [Color(0x32FFFFFF), Color(0x00FFFFFF)],
                  ),
                ),
              ),
            ),
          ?child,
        ],
      ),
    );
  }
}
