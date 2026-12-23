import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppDecorations {
  static const warmCanvas = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFCF8), AppColors.background],
  );

  static const pearlSurface = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFDFC), Color(0xFFF8F0E9)],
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
    BoxShadow(color: Color(0x1017171D), blurRadius: 8, offset: Offset(0, 2)),
    BoxShadow(color: Color(0x0B7D1B26), blurRadius: 20, offset: Offset(0, 8)),
  ];

  static BoxDecoration glossyCard({double radius = 18, bool elevated = true}) =>
      BoxDecoration(
        gradient: pearlSurface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xBFFFFBF5), width: .9),
        boxShadow: elevated ? softLayeredShadows : const [],
      );

  static BoxDecoration metallicButton({double radius = 999}) => BoxDecoration(
    gradient: metallicCrimson,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: const Color(0x80FFF8F5), width: .8),
    boxShadow: const [
      BoxShadow(color: Color(0x267D1B26), blurRadius: 8, offset: Offset(0, 3)),
    ],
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
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!disabled)
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [Color(0x32FFFFFF), Color(0x00FFFFFF)],
                ),
              ),
            ),
          ?child,
        ],
      ),
    );
  }
}
