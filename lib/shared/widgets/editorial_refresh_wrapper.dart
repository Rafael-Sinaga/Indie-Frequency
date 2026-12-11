import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import 'spinning_vinyl_loader.dart';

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

class _EditorialRefreshWrapperState extends State<EditorialRefreshWrapper> {
  final _overlayController = OverlayPortalController();
  bool _showOverlay = false;
  bool _trackingTopPull = false;
  double _topPullDistance = 0;

  bool _acceptRefreshNotification(ScrollNotification notification) {
    final customPredicate = widget.notificationPredicate;
    if (customPredicate != null && !customPredicate(notification)) return false;
    if (customPredicate == null && notification.depth > 1) return false;
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollStartNotification) {
      _trackingTopPull = notification.dragDetails != null &&
          notification.metrics.pixels <= notification.metrics.minScrollExtent;
      _topPullDistance = 0;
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
      }
      return true;
    }

    if (notification is OverscrollNotification) {
      if (notification.overscroll >= 0) {
        _resetTopPull();
        return false;
      }
      _topPullDistance += -notification.overscroll;
      return true;
    }

    return true;
  }

  void _resetTopPull() {
    _trackingTopPull = false;
    _topPullDistance = 0;
  }

  void _handleStatus(RefreshIndicatorStatus? status) {
    final show = (status == RefreshIndicatorStatus.drag &&
            _topPullDistance >= 72) ||
        status == RefreshIndicatorStatus.armed ||
        status == RefreshIndicatorStatus.snap ||
        status == RefreshIndicatorStatus.refresh;
    if (show != _showOverlay && mounted) {
      setState(() => _showOverlay = show);
      if (show) {
        _overlayController.show();
      } else {
        _overlayController.hide();
      }
    }
  }

  Future<void> _refreshWithMinimumDuration() async {
    await Future.wait<void>([
      widget.onRefresh(),
      Future<void>.delayed(const Duration(milliseconds: 1000)),
    ]);
  }

  @override
  Widget build(BuildContext context) => OverlayPortal(
    controller: _overlayController,
    overlayLocation: OverlayChildLocation.rootOverlay,
    overlayChildBuilder: (context) => Positioned.fill(
      child: AbsorbPointer(
        absorbing: true,
        child: AnimatedOpacity(
          key: const ValueKey('editorial-refresh-overlay'),
          opacity: _showOverlay ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: ColoredBox(
            key: const ValueKey('editorial-refresh-overlay-scrim'),
            color: Colors.black.withValues(alpha: 0.35),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpinningVinylLoader(
                    key: const ValueKey('editorial-refresh-vinyl'),
                    size: 56,
                    isSpinning: _showOverlay,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'MEMUAT ULANG FREKUENSI...',
                    style: GoogleFonts.spaceGrotesk(
                      color: AppColors.homeSurface,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.05,
                    ),
                  ),
                ],
              ),
            ),
          ),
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
