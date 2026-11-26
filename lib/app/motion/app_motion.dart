import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_radii.dart';

abstract final class AppMotion {
  static const pageDuration = Duration(milliseconds: 260);
  static const pressDuration = Duration(milliseconds: 140);
  static const stateDuration = Duration(milliseconds: 220);
  static const entranceDuration = Duration(milliseconds: 360);
  static const loadingDuration = Duration(milliseconds: 520);

  static const easeOut = Curves.easeOutCubic;
  static const easeInOut = Curves.easeInOutCubic;

  static CustomTransitionPage<void> page({
    required LocalKey key,
    required Widget child,
    Duration duration = pageDuration,
  }) {
    return CustomTransitionPage<void>(
      key: key,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      child: child,
      transitionsBuilder: pageTransition,
    );
  }

  static Widget pageTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = animation.drive(CurveTween(curve: easeInOut));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, .018),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Adds consistent press scale feedback without replacing a control's ripple
/// or tap callback. Nest it around the existing Material/InkWell control.
class AppPressScale extends StatefulWidget {
  const AppPressScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<AppPressScale> createState() => _AppPressScaleState();
}

class _AppPressScaleState extends State<AppPressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if ((value && !widget.enabled) || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Listener(
      behavior: HitTestBehavior.deferToChild,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && !reducedMotion ? .975 : 1,
        duration: AppMotion.pressDuration,
        curve: AppMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Branded button with animated press, disabled and in-progress states.
class AnimatedAppButton extends StatelessWidget {
  const AnimatedAppButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.isLoading = false,
    this.backgroundColor = AppColors.primary,
    this.foregroundColor = AppColors.warm100,
    this.borderRadius = AppRadii.medium,
    this.height = 48,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final bool isLoading;
  final Color backgroundColor;
  final Color foregroundColor;
  final double borderRadius;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    return AnimatedOpacity(
      duration: AppMotion.stateDuration,
      opacity: enabled ? 1 : .72,
      child: AppPressScale(
        enabled: enabled,
        child: Material(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(borderRadius),
          child: InkWell(
            onTap: enabled ? onPressed : null,
            borderRadius: BorderRadius.circular(borderRadius),
            child: SizedBox(
              height: height,
              child: Center(
                child: AnimatedSwitcher(
                  duration: AppMotion.stateDuration,
                  switchInCurve: AppMotion.easeOut,
                  switchOutCurve: AppMotion.easeInOut,
                  child: isLoading
                      ? SizedBox(
                          key: const ValueKey('button-loading'),
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: foregroundColor,
                          ),
                        )
                      : DefaultTextStyle(
                          key: const ValueKey('button-content'),
                          style: TextStyle(color: foregroundColor),
                          child: child,
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
