import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  static const _pullThreshold = 40.0;
  final _overlayController = OverlayPortalController();
  late final AnimationController _discPhase;
  late final AnimationController _completion;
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
    _discPhase = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _completion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: 1,
    );
  }

  @override
  void dispose() {
    _hideOverlayTimer?.cancel();
    _hidePortalTimer?.cancel();
    _discPhase.dispose();
    _completion.dispose();
    super.dispose();
  }

  bool _acceptRefreshNotification(ScrollNotification notification) {
    final customPredicate = widget.notificationPredicate;
    if (customPredicate != null && !customPredicate(notification)) return false;
    if (customPredicate == null && notification.depth > 1) return false;
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollStartNotification) {
      _trackingTopPull =
          notification.dragDetails != null &&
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
      final isReadingScroll =
          notification is ScrollUpdateNotification &&
          notification.dragDetails != null &&
          (notification.scrollDelta ?? 0) > 0;
      _resetTopPull();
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
      _discPhase.stop();
      setState(() {});
      _hideRefreshOverlay();
      return;
    }
    if (status == null && !_refreshing && !_completing && _pullProgress == 0) {
      _armed = false;
      _hideRefreshOverlay();
    }
  }

  void _beginRefresh() {
    if (_refreshing || !mounted) return;
    _armed = false;
    _completing = false;
    _refreshing = true;
    _completion.value = 0;
    setState(() {});
    _showRefreshOverlay();
    if (!MediaQuery.disableAnimationsOf(context)) _discPhase.repeat();
  }

  void _completeRefresh() {
    if (!_refreshing || !mounted) return;
    _refreshing = false;
    _armed = false;
    _completing = true;
    _trackingTopPull = false;
    _topPullDistance = 0;
    _pullProgress = 0;
    _discPhase.stop();
    setState(() {});
    if (MediaQuery.disableAnimationsOf(context)) {
      _completion.value = 1;
      _completing = false;
      _hideRefreshOverlay();
      return;
    }
    _completion.forward(from: 0).whenComplete(() {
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
    final discProgress = _refreshing
        ? .72
        : _completing
        ? .72 * (1 - _completion.value)
        : _pullProgress;

    return OverlayPortal(
      controller: _overlayController,
      overlayLocation: OverlayChildLocation.rootOverlay,
      overlayChildBuilder: (context) => Positioned.fill(
        child: IgnorePointer(
          ignoring: true,
          child: Stack(
            fit: StackFit.passthrough,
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
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_discPhase, _completion]),
                      builder: (context, _) => _VinylIndicator(
                        progress: discProgress,
                        rotation: _discPhase.value * math.pi * 2,
                        spinning: _refreshing,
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

class _VinylIndicator extends StatelessWidget {
  const _VinylIndicator({
    required this.progress,
    required this.rotation,
    required this.spinning,
  });

  final double progress;
  final double rotation;
  final bool spinning;

  @override
  Widget build(BuildContext context) {
    final size = 68.0 + progress * 10;
    return Transform.scale(
      scale: .72 + progress * .28,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Transform.rotate(
              angle: spinning ? rotation : progress * math.pi * .7,
              child: CustomPaint(painter: _VinylPainter()),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: .22),
                      Colors.transparent,
                      Colors.white.withValues(alpha: .04),
                    ],
                    stops: const [0, .43, 1],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VinylPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF1C1917));
    for (final fraction in [.72, .77, .82, .87, .92, .97]) {
      canvas.drawCircle(
        center,
        radius * fraction,
        Paint()
          ..color = const Color(0xFF625B56).withValues(alpha: .42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .55,
      );
    }
    canvas.drawCircle(
      center,
      radius * .37,
      Paint()..color = const Color(0xFFC52E3E),
    );
    canvas.drawCircle(
      center,
      radius * .31,
      Paint()
        ..color = const Color(0xFFF3EAE3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    canvas.drawCircle(
      center,
      radius * .055,
      Paint()..color = const Color(0xFFF3EAE3),
    );
  }

  @override
  bool shouldRepaint(covariant _VinylPainter oldDelegate) => false;
}
