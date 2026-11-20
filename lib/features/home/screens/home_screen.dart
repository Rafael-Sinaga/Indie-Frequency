import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/motion/app_motion.dart';
import '../../../shared/widgets/app_loading_image.dart';
import '../../profile/ticket_navigation.dart';
import '../../concerts/data/concert_demo_data.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.lg,
          ),
          children: [
            _HomeHeader(),
            const SizedBox(height: 14),
            _SearchRow(),
            const SizedBox(height: 14),
            const _RadarHero(),
            const SizedBox(height: 14),
            _ArtistSection(onSeeAll: () => context.go(RouteNames.discover)),
            const SizedBox(height: 14),
            const _CircleFindsSection(),
            const SizedBox(height: 14),
            const _MoreFromCircleSection(),
            const SizedBox(height: 14),
            const _UpcomingConcertsSection(),
          ],
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HAI',
              style: _bodyStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.homeSecondaryText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'USER',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 28,
                height: 1,
                fontWeight: FontWeight.w700,
                color: AppColors.homeAccent,
              ),
            ),
          ],
        ),
        Row(
          children: [
            _HeaderIconButton(
              label: 'Notifikasi',
              iconPath: 'assets/icons/bell.svg',
              bordered: true,
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Notifikasi belum tersedia.')),
                );
              },
            ),
            const SizedBox(width: AppSpacing.sm),
            _HeaderIconButton(
              label: 'Tiket saya',
              iconPath: 'assets/icons/tickets.svg',
              bordered: false,
              onTap: () => openMyTickets(context),
            ),
            const SizedBox(width: AppSpacing.sm),
            Semantics(
              button: true,
              label: 'Profil',
              child: AppPressScale(
                child: InkWell(
                  onTap: () => context.go(RouteNames.profile),
                  borderRadius: BorderRadius.circular(20),
                  child: ClipOval(
                    child: AppLoadingImage(
                      path: 'assets/images/profile-avatar.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.label,
    required this.iconPath,
    required this.bordered,
    required this.onTap,
  });

  final String label;
  final String iconPath;
  final bool bordered;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: AppPressScale(
          child: Material(
            color: bordered ? AppColors.homeSurface : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: bordered
                      ? Border.all(color: AppColors.homeBorder)
                      : null,
                ),
                alignment: Alignment.center,
                child: SvgPicture.asset(iconPath),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchRow extends StatefulWidget {
  @override
  State<_SearchRow> createState() => _SearchRowState();
}

class _SearchRowState extends State<_SearchRow> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() {
      if (mounted) setState(() => _focused = _focusNode.hasFocus);
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _submitSearch(String value) {
    final keyword = value.trim();
    if (keyword.isEmpty) return;

    final location = Uri(
      path: RouteNames.discover,
      queryParameters: {'q': keyword},
    );
    context.go(location.toString());
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: AnimatedContainer(
            duration: AppMotion.stateDuration,
            curve: AppMotion.easeOut,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.homeSurface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: _focused ? AppColors.homeAccent : AppColors.homeBorder,
              ),
            ),
            child: Row(
              children: [
                SvgPicture.asset('assets/icons/search.svg'),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const ValueKey('home-search'),
                    controller: _controller,
                    focusNode: _focusNode,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: _submitSearch,
                    style: _bodyStyle(
                      fontSize: 14,
                      color: AppColors.homePrimaryText,
                    ),
                    cursorColor: AppColors.homeAccent,
                    decoration: InputDecoration(
                      hintText: 'Cari artis, lagu, genre...',
                      hintStyle: _bodyStyle(
                        fontSize: 14,
                        color: AppColors.homeSecondaryText,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (_controller.text.isNotEmpty)
                  AppPressScale(
                    child: IconButton(
                      tooltip: 'Hapus pencarian',
                      onPressed: () {
                        _controller.clear();
                        setState(() {});
                      },
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints.tightFor(
                        width: 32,
                        height: 32,
                      ),
                      padding: EdgeInsets.zero,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: AppColors.homeSecondaryText,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _RoundIconButton(
          label: 'Filter',
          iconPath: 'assets/icons/filter.svg',
          size: 48,
          onTap: () => context.go(RouteNames.discover),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.label,
    required this.iconPath,
    required this.size,
    required this.onTap,
  });

  final String label;
  final String iconPath;
  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: AppPressScale(
        child: Material(
          color: AppColors.homeSurface,
          borderRadius: BorderRadius.circular(size / 2),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(size / 2),
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(size / 2),
                border: Border.all(color: AppColors.homeBorder),
              ),
              child: SvgPicture.asset(iconPath),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarHero extends StatelessWidget {
  const _RadarHero();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        height: 250,
        decoration: BoxDecoration(
          color: AppColors.homeSurface,
          border: Border.all(color: AppColors.homeBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AppLoadingImage(
              path: 'assets/images/radar-hero.png',
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, 0.35, 1],
                  colors: [
                    Color(0x00080A08),
                    Color(0x2E080A08),
                    Color(0xFA080A08),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 12,
              left: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.homeAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'THE RADAR',
                  style: GoogleFonts.oswald(
                    fontSize: 12,
                    height: 1,
                    fontWeight: FontWeight.w600,
                    color: AppColors.homeBackground,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 106,
              left: 15,
              right: 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LOW HUMS',
                    style: GoogleFonts.oswald(
                      fontSize: 32,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                      color: AppColors.homePrimaryText,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Psych-rock independen. Gitar fuzz,\nfrekuensi larut malam.',
                    style: _bodyStyle(
                      fontSize: 13,
                      height: 17 / 13,
                      color: AppColors.homePrimaryText,
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 15,
              bottom: 15,
              child: AppPressScale(
                child: Material(
                  color: AppColors.homeAccent,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    onTap: () =>
                        context.go('${RouteNames.discover}?category=music'),
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Jelajahi Artis',
                            style: _bodyStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homeBackground,
                            ),
                          ),
                          const SizedBox(width: 8),
                          SvgPicture.asset('assets/icons/arrow-right.svg'),
                        ],
                      ),
                    ),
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

class _ArtistSection extends StatelessWidget {
  const _ArtistSection({required this.onSeeAll});

  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'DI LUAR ARUS UTAMA',
          actionLabel: 'Lihat Semua',
          onAction: onSeeAll,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _ArtistCard(
                imagePath: 'assets/images/artist-soren.png',
                name: 'SOREN',
                genre: 'Indie Pop',
                onTap: () =>
                    _showArtistPlaceholder(context, 'SOREN', 'Indie Pop'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _ArtistCard(
                imagePath: 'assets/images/artist-ellis-wren.png',
                name: 'ELLIS WREN',
                genre: 'Alternative Folk',
                onTap: () => _showArtistPlaceholder(
                  context,
                  'ELLIS WREN',
                  'Alternative Folk',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.oswald(
              fontSize: 18,
              height: 1.2,
              fontWeight: FontWeight.w600,
              color: AppColors.homePrimaryText,
            ),
          ),
        ),
        if (actionLabel != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Semantics(
            button: true,
            label: actionLabel,
            child: AppPressScale(
              child: InkWell(
                onTap: onAction,
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    actionLabel!,
                    style: _bodyStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeAccent,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ArtistCard extends StatelessWidget {
  const _ArtistCard({
    required this.imagePath,
    required this.name,
    required this.genre,
    required this.onTap,
  });

  final String imagePath;
  final String name;
  final String genre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      child: Material(
        color: AppColors.homeSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.homeBorder),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 124,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppLoadingImage(path: imagePath, fit: BoxFit.cover),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00080A08), Color(0xCC080A08)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 10,
                      right: 8,
                      bottom: 9,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _bodyStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                          Text(
                            genre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _bodyStyle(
                              fontSize: 11,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                        ],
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

class _CircleFindsSection extends StatelessWidget {
  const _CircleFindsSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'TEMUAN LINGKARANMU'),
        const SizedBox(height: AppSpacing.xs),
        const _CircleFindRow(
          avatarPath: 'assets/images/avatar-mia.png',
          title: 'Mia menemukan',
          detail: 'The Midnight Echoes',
        ),
        const SizedBox(height: AppSpacing.xs),
        const _CircleFindRow(
          avatarPath: 'assets/images/avatar-alex.png',
          title: 'Alex membagikan',
          detail: 'Low Hums - The Radar',
        ),
      ],
    );
  }
}

class _CircleFindRow extends StatelessWidget {
  const _CircleFindRow({
    required this.avatarPath,
    required this.title,
    required this.detail,
  });

  final String avatarPath;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      child: Material(
        color: AppColors.homeSurface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => context.go(RouteNames.discover),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.homeBorder),
            ),
            child: Row(
              children: [
                _Avatar(path: avatarPath, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 13,
                          color: AppColors.homeSecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                _ShareButton(iconPath: 'assets/icons/share-discovery.svg'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MoreFromCircleSection extends StatelessWidget {
  const _MoreFromCircleSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(title: 'LAINNYA DARI LINGKARANMU'),
        const SizedBox(height: AppSpacing.xs),
        const _SharedActivityCard(
          avatarPath: 'assets/images/avatar-mia.png',
          person: 'Mia membagikan',
          item: 'Ellis Wren · Alternative folk',
          quote: '“Temuan tenang larut malam. Mulai dari sesi akustiknya.”',
          backgroundColor: AppColors.homeSurface,
        ),
        const SizedBox(height: AppSpacing.xs),
        const _SharedActivityCard(
          avatarPath: 'assets/images/avatar-alex.png',
          person: 'Alex menyarankan',
          item: 'Soren · Indie pop',
          quote:
              '“Untuk jalan keliling kota nanti. Gitar cerah, unik dan indah.”',
          backgroundColor: AppColors.homeRaisedSurface,
        ),
      ],
    );
  }
}

class _SharedActivityCard extends StatelessWidget {
  const _SharedActivityCard({
    required this.avatarPath,
    required this.person,
    required this.item,
    required this.quote,
    required this.backgroundColor,
  });

  final String avatarPath;
  final String person;
  final String item;
  final String quote;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          onTap: () => context.go(RouteNames.profile),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              children: [
                Row(
                  children: [
                    _Avatar(path: avatarPath, size: 34),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            person,
                            style: _bodyStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _bodyStyle(
                              fontSize: 13,
                              color: AppColors.homeSecondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ShareButton(iconPath: 'assets/icons/share-feed.svg'),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    quote,
                    style: _bodyStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      color: AppColors.homeSecondaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareButton extends StatelessWidget {
  const _ShareButton({required this.iconPath});

  final String iconPath;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Bagikan',
      child: AppPressScale(
        child: InkWell(
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Fitur bagikan belum tersedia.')),
          ),
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: 32,
            height: 32,
            child: Center(child: SvgPicture.asset(iconPath)),
          ),
        ),
      ),
    );
  }
}

class _UpcomingConcertsSection extends StatelessWidget {
  const _UpcomingConcertsSection();

  @override
  Widget build(BuildContext context) {
    final events = demoConcerts.take(2).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeading(
          title: 'KONSER MENDATANG',
          actionLabel: 'Lihat Semua',
          onAction: () => context.go(RouteNames.concerts),
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _ConcertCard(event: events[0])),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _ConcertCard(event: events[1])),
          ],
        ),
      ],
    );
  }
}

class _ConcertCard extends StatelessWidget {
  const _ConcertCard({required this.event});
  final ConcertEvent event;

  @override
  Widget build(BuildContext context) => AppPressScale(
    child: Material(
      color: AppColors.homeSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      child: InkWell(
        onTap: () => context.push(RouteNames.concertDetailsPath(event.id)),
        borderRadius: BorderRadius.circular(8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: AspectRatio(
            aspectRatio: 153 / 240,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppLoadingImage(path: event.artwork, fit: BoxFit.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.35, 1],
                      colors: [Color(0x00080A08), Color(0xE6080A08)],
                    ),
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 8,
                  bottom: 9,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.dateLabel.split('\u00B7').first.trim(),
                        style: _bodyStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homeAccent,
                        ),
                      ),
                      Text(
                        event.title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.oswald(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      Text(
                        event.venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 11,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'LIHAT DETAIL  â†’',
                        style: _bodyStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.homeAccent,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.path, required this.size});

  final String path;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipOval(
      child: AppLoadingImage(
        path: path,
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}

void _showArtistPlaceholder(BuildContext context, String name, String genre) {
  final query = Uri(queryParameters: {'name': name, 'genre': genre}).query;
  context.push('${RouteNames.artistDetails}?$query');
}

TextStyle _bodyStyle({
  required double fontSize,
  required Color color,
  FontWeight? fontWeight,
  double? height,
}) {
  return GoogleFonts.spaceGrotesk(
    fontSize: fontSize,
    color: color,
    fontWeight: fontWeight ?? FontWeight.w400,
    height: height,
  );
}
