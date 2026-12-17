import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';

/// Pull-to-refresh behavior with an editorial overlay instead of a Material spinner.
class EditorialRefreshWrapper extends StatefulWidget {
  const EditorialRefreshWrapper({
    super.key,
    required this.onRefresh,
    required this.child,
    this.notificationPredicate,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final bool Function(ScrollNotification)? notificationPredicate;

  @override
  State<EditorialRefreshWrapper> createState() =>
      _EditorialRefreshWrapperState();
}

class _EditorialRefreshWrapperState extends State<EditorialRefreshWrapper>
    with TickerProviderStateMixin {
  static const _pullThreshold = 72.0;
  final _overlayController = OverlayPortalController();
  late final AnimationController _wavePhase;
  late final AnimationController _waveCompletion;
  bool _showOverlay = false;
  bool _trackingTopPull = false;
  bool _hapticTriggered = false;
  bool _refreshing = false;
  bool _completing = false;
  bool _armed = false;
  double _topPullDistance = 0;
  double _pullProgress = 0;
  Timer? _hideOverlayTimer;
  Timer? _hidePortalTimer;

  @override
  void initState() {
    super.initState();
    _wavePhase = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _waveCompletion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1,
    );
  }

  @override
  void dispose() {
    _hideOverlayTimer?.cancel();
    _hidePortalTimer?.cancel();
    _wavePhase.dispose();
    _waveCompletion.dispose();
    super.dispose();
  }

  bool _acceptRefreshNotification(ScrollNotification notification) {
    final customPredicate = widget.notificationPredicate;
    if (customPredicate != null && !customPredicate(notification)) return false;
    if (customPredicate == null && notification.depth > 1) return false;
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollStartNotification) {
      _trackingTopPull = notification.dragDetails != null &&
          notification.metrics.pixels <= notification.metrics.minScrollExtent;
      _topPullDistance = 0;
      _hapticTriggered = false;
      _setPullProgress(0);
      return _trackingTopPull;
    }

    if (notification is ScrollEndNotification) {
      _resetTopPull();
      return true;
    }
    if (!_trackingTopPull) return false;
    if (notification.metrics.pixels > notification.metrics.minScrollExtent) {
      final isReadingScroll = notification is ScrollUpdateNotification &&
          notification.dragDetails != null &&
          (notification.scrollDelta ?? 0) > 0;
      _resetTopPull();
      // Forward the reversing delta so RefreshIndicator can unwind its own
      // drag progress before the end notification cancels the gesture.
      return isReadingScroll;
    }

    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta ?? 0;
      if (notification.dragDetails != null && delta > 0) {
        _resetTopPull();
        return true;
      }
      if (notification.dragDetails != null && delta < 0) {
        _topPullDistance += -delta;
        _setPullProgress(_topPullDistance / _pullThreshold);
      }
      return true;
    }

    if (notification is OverscrollNotification) {
      if (notification.overscroll >= 0) {
        _resetTopPull();
        return false;
      }
      _topPullDistance += -notification.overscroll;
      _setPullProgress(_topPullDistance / _pullThreshold);
      return true;
    }

    return true;
  }

  void _resetTopPull() {
    _trackingTopPull = false;
    _topPullDistance = 0;
    _setPullProgress(0);
  }

  void _setPullProgress(double value) {
    final progress = value.clamp(0.0, 1.0).toDouble();
    if (progress >= 1 && !_hapticTriggered) {
      _hapticTriggered = true;
      unawaited(HapticFeedback.lightImpact());
    }
    if (progress != _pullProgress && mounted) {
      setState(() => _pullProgress = progress);
    }
    if (progress > 0) {
      _showRefreshOverlay();
    } else if (!_refreshing && !_armed && !_completing) {
      _hideRefreshOverlay();
    }
  }

  void _showRefreshOverlay() {
    _hideOverlayTimer?.cancel();
    _hidePortalTimer?.cancel();
    if (!_showOverlay && mounted) setState(() => _showOverlay = true);
    _overlayController.show();
  }

  void _hideRefreshOverlay({Duration delay = Duration.zero}) {
    _hideOverlayTimer?.cancel();
    _hidePortalTimer?.cancel();
    _hideOverlayTimer = Timer(delay, () {
      if (!mounted) return;
      if (_showOverlay) setState(() => _showOverlay = false);
      final fadeDuration = MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220);
      _hidePortalTimer = Timer(fadeDuration, () {
        if (mounted && !_showOverlay) _overlayController.hide();
      });
    });
  }

  void _handleStatus(RefreshIndicatorStatus? status) {
    if (!mounted) return;
    if (status == RefreshIndicatorStatus.refresh) {
      _beginRefresh();
      return;
    }
    if (status == RefreshIndicatorStatus.done) {
      _completeRefresh();
      return;
    }
    if (status == RefreshIndicatorStatus.armed ||
        status == RefreshIndicatorStatus.snap) {
      _armed = true;
      _showRefreshOverlay();
      return;
    }
    if (status == RefreshIndicatorStatus.canceled) {
      _armed = false;
      _completing = false;
      _refreshing = false;
      _wavePhase.stop();
      setState(() {});
      _hideRefreshOverlay();
      return;
    }
    if (status == null &&
        !_refreshing &&
        !_completing &&
        _pullProgress == 0) {
      _armed = false;
      _hideRefreshOverlay();
    }
  }

  void _beginRefresh() {
    if (_refreshing || !mounted) return;
    _armed = false;
    _completing = false;
    _refreshing = true;
    _waveCompletion.value = 0;
    setState(() {});
    _showRefreshOverlay();
    if (!MediaQuery.disableAnimationsOf(context)) _wavePhase.repeat();
  }

  void _completeRefresh() {
    if (!_refreshing || !mounted) return;
    _refreshing = false;
    _armed = false;
    _completing = true;
    _trackingTopPull = false;
    _topPullDistance = 0;
    _pullProgress = 0;
    _wavePhase.stop();
    setState(() {});
    if (MediaQuery.disableAnimationsOf(context)) {
      _waveCompletion.value = 1;
      _completing = false;
      _hideRefreshOverlay();
      return;
    }
    _waveCompletion.forward(from: 0).whenComplete(() {
      if (!mounted) return;
      _completing = false;
      _hideRefreshOverlay();
    });
  }

  Future<void> _refreshWithMinimumDuration() async {
    _beginRefresh();
    try {
      await Future.wait<void>([
        widget.onRefresh(),
        Future<void>.delayed(const Duration(milliseconds: 1000)),
      ]);
    } finally {
      _completeRefresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final transitionDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final centerIndicator = _refreshing || _completing;
    final waveProgress = _refreshing
        ? .72
        : _completing
        ? .72 * (1 - _waveCompletion.value)
        : _pullProgress;

    return OverlayPortal(
      controller: _overlayController,
      overlayLocation: OverlayChildLocation.rootOverlay,
      overlayChildBuilder: (context) => Positioned.fill(
        child: IgnorePointer(
          ignoring: true,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedOpacity(
                opacity: _refreshing ? 1 : 0,
                duration: transitionDuration,
                curve: Curves.easeInOut,
                child: ColoredBox(
                  key: const ValueKey('editorial-refresh-overlay-scrim'),
                  color: Colors.black.withValues(alpha: .35),
                ),
              ),
              AnimatedAlign(
                duration: transitionDuration,
                curve: Curves.easeOutCubic,
                alignment: centerIndicator
                    ? Alignment.center
                    : Alignment.topCenter,
                child: Padding(
                  padding: EdgeInsets.only(
                    top: centerIndicator
                        ? 0
                        : MediaQuery.viewPaddingOf(context).top + 12,
                  ),
                  child: AnimatedOpacity(
                    key: const ValueKey('editorial-refresh-overlay'),
                    opacity: _showOverlay ? 1 : 0,
                    duration: transitionDuration,
                    curve: Curves.easeInOut,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.homeSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.homeBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedBuilder(
                            animation: Listenable.merge([
                              _wavePhase,
                              _waveCompletion,
                            ]),
                            builder: (context, _) => SizedBox(
                              width: 42,
                              height: 18,
                              child: CustomPaint(
                                key: const ValueKey('editorial-refresh-wave'),
                                painter: _PulseFrequencyWavePainter(
                                  progress: waveProgress,
                                  phase: _wavePhase.value * math.pi * 2,
                                  loading: _refreshing,
                                  color: AppColors.homeAccent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            _refreshing
                                ? 'MEMUAT ULANG FREKUENSI...'
                                : _completing
                                ? 'FREKUENSI DIPERBARUI'
                                : 'TARIK UNTUK MENYEGARKAN',
                            style: GoogleFonts.spaceGrotesk(
                              color: AppColors.homePrimaryText,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .65,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      child: RefreshIndicator.noSpinner(
        triggerMode: RefreshIndicatorTriggerMode.onEdge,
        onRefresh: _refreshWithMinimumDuration,
        onStatusChange: _handleStatus,
        notificationPredicate: _acceptRefreshNotification,
        child: widget.child,
      ),
    );
  }
}

class _PulseFrequencyWavePainter extends CustomPainter {
  const _PulseFrequencyWavePainter({
    required this.progress,
    required this.phase,
    required this.loading,
    required this.color,
  });

  final double progress;
  final double phase;
  final bool loading;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final amplitude = loading
        ? 3.5 + math.sin(phase * .35) * .35
        : progress.clamp(0.0, 1.0).toDouble() * 4.6;
    final path = Path();
    for (var step = 0; step <= 36; step++) {
      final x = size.width * step / 36;
      final y = size.height / 2 +
          math.sin((x / size.width * math.pi * 4) + (loading ? phase : 0)) *
              amplitude;
      if (step == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PulseFrequencyWavePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      phase != oldDelegate.phase ||
      loading != oldDelegate.loading ||
      color != oldDelegate.color;
}
