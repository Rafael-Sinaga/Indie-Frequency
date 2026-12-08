import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/motion/app_motion.dart';
import '../../../shared/widgets/app_loading_image.dart';
import '../../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../profile/ticket_navigation.dart';
import '../../concerts/data/concert_demo_data.dart';
import '../../concerts/data/demo_booking_store.dart';
import '../../profile/data/local_profile_store.dart';

enum _HomeConcertSort { soonest }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _HomeConcertSort _concertSort = _HomeConcertSort.soonest;
  int _refreshTick = 0;

  Future<void> _handleRefresh() async {
    await LocalProfileStore().refresh();
    await DemoBookingStore().getBookings();
    if (!mounted) return;
    setState(() => _refreshTick++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: EditorialRefreshWrapper(
          onRefresh: _handleRefresh,
          child: ListView(
            key: ValueKey('home-feed-$_refreshTick'),
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              24,
              20,
              MediaQuery.of(context).padding.bottom + 96,
            ),
            children: [
              _HomeHeader(),
              const SizedBox(height: 20),
              const _RadarHero(),
              const SizedBox(height: 32),
              _ArtistSection(onSeeAll: () => context.go(RouteNames.discover)),
              const SizedBox(height: 28),
              const _CircleFindsSection(),
              const SizedBox(height: 28),
              const _MoreFromCircleSection(),
              const SizedBox(height: 28),
              _UpcomingConcertsSection(sortOrder: _concertSort),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'INDIE FREQUENCY',
                style: GoogleFonts.oswald(
                  fontSize: 25,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: .6,
                  color: AppColors.homePrimaryText,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'SUARA DARI LUAR ARUS UTAMA',
                style: _bodyStyle(
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  color: AppColors.red500,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            _HeaderIconButton(
              label: 'Tiket saya',
              iconPath: 'assets/icons/tickets.svg',
              bordered: false,
              onTap: () => openMyTickets(context),
            ),
            const SizedBox(width: AppSpacing.sm),
            ValueListenableBuilder<int>(
              valueListenable: LocalProfileStore.revision,
              builder: (context, _, _) => FutureBuilder<Uint8List?>(
                future: LocalProfileStore().loadAvatarBytes(),
                builder: (context, snapshot) {
                  final bytes = snapshot.data;
                  return Semantics(
                    button: true,
                    label: 'Profil',
                    child: AppPressScale(
                      child: InkWell(
                        onTap: () => context.go(RouteNames.profile),
                        borderRadius: BorderRadius.circular(20),
                        child: ClipOval(
                          child: bytes != null
                              ? Image.memory(
                                  bytes,
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                )
                              : AppLoadingImage(
                                  path: 'assets/images/profile-avatar.png',
                                  width: 40,
                                  height: 40,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                    ),
                  );
                },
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

class _RadarHero extends StatelessWidget {
  const _RadarHero();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 324,
        decoration: BoxDecoration(
          color: AppColors.homeSurface,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(22),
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
                    Color(0x00000000),
                    Color(0x66000000),
                    Color(0xD1000000),
                  ],
                ),
              ),
            ),
            Positioned(
              top: 14,
              left: 14,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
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
                    color: const Color(0xFFFFFAF6),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 144,
              left: 15,
              right: 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LOW HUMS',
                    style: GoogleFonts.oswald(
                      fontSize: 42,
                      height: 1.1,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFFFFFAF6),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Psych-rock independen. Gitar fuzz,\nfrekuensi larut malam.',
                    style: _bodyStyle(
                      fontSize: 13,
                      height: 17 / 13,
                      color: const Color(0xFFFFFAF6),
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
                        horizontal: 16,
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
                              color: const Color(0xFFFFFAF6),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SvgPicture.asset(
                            'assets/icons/arrow-right.svg',
                            colorFilter: const ColorFilter.mode(
                              Color(0xFFFFFAF6),
                              BlendMode.srcIn,
                            ),
                          ),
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
        SizedBox(
          height: 244,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 6,
                child: _ArtistCard(
                  imagePath: 'assets/images/artist-soren.png',
                  name: 'SOREN',
                  genre: 'Indie Pop',
                  tag: 'SOROTAN',
                  height: 244,
                  onTap: () =>
                      _showArtistPlaceholder(context, 'SOREN', 'Indie Pop'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    Expanded(
                      child: _ArtistCard(
                        imagePath: 'assets/images/artist-ellis-wren.png',
                        name: 'ELLIS WREN',
                        genre: 'Alternative Folk',
                        height: 118,
                        onTap: () => _showArtistPlaceholder(
                          context,
                          'ELLIS WREN',
                          'Alternative Folk',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: _ArtistCard(
                        imagePath: 'assets/images/kai-noir.png',
                        name: 'LOW HUMS',
                        genre: 'Psych Rock',
                        height: 118,
                        onTap: () => _showArtistPlaceholder(
                          context,
                          'LOW HUMS',
                          'Psych Rock',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
    this.tag,
    this.height = 124,
  });

  final String imagePath;
  final String name;
  final String genre;
  final VoidCallback onTap;
  final String? tag;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AppPressScale(
      child: Material(
        color: AppColors.homeSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.homeBorder),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: height,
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
                        stops: [0.32, 1],
                        colors: [Color(0x0017171D), Color(0xE017171D)],
                      ),
                    ),
                  ),
                  if (tag != null)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          tag!,
                          style: _bodyStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFFFFAF6),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.oswald(
                            fontSize: tag != null ? 18 : 15,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFFFFAF6),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          genre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _bodyStyle(
                            fontSize: 11,
                            color: const Color(0xFFEAE2DC),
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
        borderRadius: BorderRadius.circular(3),
        child: InkWell(
          onTap: () => context.go(RouteNames.discover),
          borderRadius: BorderRadius.circular(3),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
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
                _ShareButton(
                  iconPath: 'assets/icons/share-discovery.svg',
                  message: '$title $detail',
                ),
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
                    _ShareButton(
                      iconPath: 'assets/icons/share-feed.svg',
                      message: '$person $item $quote',
                    ),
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
  const _ShareButton({required this.iconPath, required this.message});

  final String iconPath;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Bagikan',
      child: AppPressScale(
        child: InkWell(
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: message));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Temuan disalin.')),
              );
            }
          },
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Center(child: SvgPicture.asset(iconPath)),
          ),
        ),
      ),
    );
  }
}

class _UpcomingConcertsSection extends StatelessWidget {
  const _UpcomingConcertsSection({required this.sortOrder});

  final _HomeConcertSort sortOrder;

  @override
  Widget build(BuildContext context) {
    final events = demoConcerts.toList()
      ..sort((a, b) => sortOrder == _HomeConcertSort.soonest
          ? a.dateTime.compareTo(b.dateTime)
          : b.dateTime.compareTo(a.dateTime));
    final visibleEvents = events.take(2).toList();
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
            Expanded(child: _ConcertCard(event: visibleEvents[0])),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: _ConcertCard(event: visibleEvents[1])),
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
        borderRadius: BorderRadius.circular(3),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      child: InkWell(
        onTap: () => context.push(RouteNames.concertDetailsPath(event.id)),
        borderRadius: BorderRadius.circular(3),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(2),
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
                      colors: [Color(0x00000000), Color(0xD1000000)],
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
                          color: const Color(0xFFFFFAF6),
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
                          color: const Color(0xFFFFFAF6),
                        ),
                      ),
                      Text(
                        event.venue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _bodyStyle(
                          fontSize: 11,
                          color: const Color(0xFFFFFAF6),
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
