import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

enum AppFeedbackVariant { success, error, warning, info }

/// Centered modal pop-up notification replacing bottom SnackBars so feedback
/// never collides with the floating mini-player or bottom navigation bar.
class AppFeedbackPopup extends StatefulWidget {
  const AppFeedbackPopup({
    required this.message,
    this.title,
    this.variant = AppFeedbackVariant.info,
    this.actionLabel = 'Mengerti',
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.autoDismissAfter,
    super.key,
  });

  final String message;
  final String? title;
  final AppFeedbackVariant variant;
  final String actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final Duration? autoDismissAfter;

  static Future<void> show(
    BuildContext context, {
    required String message,
    String? title,
    AppFeedbackVariant variant = AppFeedbackVariant.info,
    String actionLabel = 'Mengerti',
    VoidCallback? onAction,
    String? secondaryActionLabel,
    VoidCallback? onSecondaryAction,
    Duration? autoDismissAfter,
  }) {
    return showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Tutup notifikasi',
      barrierColor: Colors.black.withValues(alpha: 0.48),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) => AppFeedbackPopup(
        message: message,
        title: title,
        variant: variant,
        actionLabel: actionLabel,
        onAction: onAction,
        secondaryActionLabel: secondaryActionLabel,
        onSecondaryAction: onSecondaryAction,
        autoDismissAfter: autoDismissAfter,
      ),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeIn,
        );
        return FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static Future<void> success(
    BuildContext context, {
    required String message,
    String? title,
    Duration? autoDismissAfter,
  }) =>
      show(
        context,
        message: message,
        title: title,
        variant: AppFeedbackVariant.success,
        autoDismissAfter: autoDismissAfter,
      );

  static Future<void> error(
    BuildContext context, {
    required String message,
    String? title,
    String? secondaryActionLabel,
    VoidCallback? onSecondaryAction,
  }) =>
      show(
        context,
        message: message,
        title: title,
        variant: AppFeedbackVariant.error,
        secondaryActionLabel: secondaryActionLabel,
        onSecondaryAction: onSecondaryAction,
      );

  static Future<void> warning(
    BuildContext context, {
    required String message,
    String? title,
  }) =>
      show(
        context,
        message: message,
        title: title,
        variant: AppFeedbackVariant.warning,
      );

  static Future<void> info(
    BuildContext context, {
    required String message,
    String? title,
    Duration? autoDismissAfter,
  }) =>
      show(
        context,
        message: message,
        title: title,
        variant: AppFeedbackVariant.info,
        autoDismissAfter: autoDismissAfter,
      );

  @override
  State<AppFeedbackPopup> createState() => _AppFeedbackPopupState();
}

class _AppFeedbackPopupState extends State<AppFeedbackPopup> {
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    final delay = widget.autoDismissAfter;
    if (delay != null) {
      _dismissTimer = Timer(delay, () {
        if (mounted) Navigator.of(context, rootNavigator: true).maybePop();
      });
    }
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = _variantStyle(widget.variant);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Material(
          key: ValueKey('app-feedback-popup-${widget.variant.name}'),
          color: AppColors.surface,
          elevation: 16,
          shadowColor: AppColors.ink950.withValues(alpha: 0.24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: style.color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Icon(style.icon, color: style.color, size: 26),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    widget.title ?? style.defaultTitle,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.secondaryText,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      if (widget.secondaryActionLabel != null &&
                          widget.onSecondaryAction != null) ...[
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              Navigator.of(context, rootNavigator: true).pop();
                              widget.onSecondaryAction!();
                            },
                            child: Text(widget.secondaryActionLabel!),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton(
                          key: const ValueKey('app-feedback-popup-confirm'),
                          style: FilledButton.styleFrom(
                            backgroundColor: style.color,
                            foregroundColor: AppColors.lightSurface,
                          ),
                          onPressed: () {
                            Navigator.of(context, rootNavigator: true).pop();
                            widget.onAction?.call();
                          },
                          child: Text(widget.actionLabel),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  _VariantStyle _variantStyle(AppFeedbackVariant variant) => switch (variant) {
    AppFeedbackVariant.success => const _VariantStyle(
      icon: Icons.check_circle_outline_rounded,
      color: AppColors.success,
      defaultTitle: 'Berhasil',
    ),
    AppFeedbackVariant.error => const _VariantStyle(
      icon: Icons.error_outline_rounded,
      color: AppColors.error,
      defaultTitle: 'Terjadi Kesalahan',
    ),
    AppFeedbackVariant.warning => const _VariantStyle(
      icon: Icons.warning_amber_rounded,
      color: AppColors.warning,
      defaultTitle: 'Perhatian',
    ),
    AppFeedbackVariant.info => const _VariantStyle(
      icon: Icons.info_outline_rounded,
      color: AppColors.primary,
      defaultTitle: 'Informasi',
    ),
  };
}

class _VariantStyle {
  const _VariantStyle({
    required this.icon,
    required this.color,
    required this.defaultTitle,
  });

  final IconData icon;
  final Color color;
  final String defaultTitle;
}
