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
  bool _showOverlay = false;

  void _handleStatus(RefreshIndicatorStatus? status) {
    final show = status == RefreshIndicatorStatus.drag ||
        status == RefreshIndicatorStatus.armed ||
        status == RefreshIndicatorStatus.snap ||
        status == RefreshIndicatorStatus.refresh;
    if (show != _showOverlay && mounted) {
      setState(() => _showOverlay = show);
    }
  }

  Future<void> _refreshWithMinimumDuration() async {
    await Future.wait<void>([
      widget.onRefresh(),
      Future<void>.delayed(const Duration(milliseconds: 1000)),
    ]);
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      RefreshIndicator.noSpinner(
        onRefresh: _refreshWithMinimumDuration,
        onStatusChange: _handleStatus,
        notificationPredicate:
            widget.notificationPredicate ??
            (notification) => notification.depth <= 1,
        child: widget.child,
      ),
      IgnorePointer(
        child: AnimatedOpacity(
          key: const ValueKey('editorial-refresh-overlay'),
          opacity: _showOverlay ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: ColoredBox(
            color: const Color(0x6617171D),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SpinningVinylLoader(
                    key: ValueKey('editorial-refresh-vinyl'),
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
    ],
  );
}
