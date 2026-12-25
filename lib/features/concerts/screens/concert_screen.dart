import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/motion/app_motion.dart';
import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_decorations.dart';
import '../../../core/auth/auth_gate.dart';
import '../../../core/services/indie_concert_service.dart';
import '../../../shared/widgets/catalog_empty_state.dart';
import '../../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../profile/data/local_profile_store.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../data/concert_demo_data.dart';
import '../data/concert_ticketing.dart';
import '../data/demo_booking_store.dart';
import '../widgets/concert_event_poster.dart';

class ConcertsScreen extends StatefulWidget {
  const ConcertsScreen({super.key});

  @override
  State<ConcertsScreen> createState() => _ConcertsScreenState();
}

class _ConcertsScreenState extends State<ConcertsScreen> {
  static const _demoNoticeSeenKey = 'has_seen_concert_demo_notice';
  final _search = TextEditingController();
  String _genre = 'Semua genre';
  late DateTime _visibleMonth;
  DateTime? _selectedDate;
  List<ConcertEvent> _concerts = const [];
  bool _showAllUpcoming = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final today = _dateOnly(DateTime.now());
    _concerts = List<ConcertEvent>.of(liveConcerts);
    final upcoming = _upcomingEvents(today)
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    _selectedDate = null;
    final initialDate = upcoming.isEmpty ? today : upcoming.first.dateTime;
    _visibleMonth = DateTime(initialDate.year, initialDate.month);
    _loadConcerts();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showConcertDemoNoticeIfNeeded();
    });
  }

  Future<void> _showConcertDemoNoticeIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || prefs.getBool(_demoNoticeSeenKey) == true) return;
    await _showConcertDemoNotice();
  }

  Future<void> _showConcertDemoNotice() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: AppDecorations.glossyCard(radius: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: AppDecorations.glossyChipActive(),
                child: Text(
                  'INFO DEMO',
                  style: _body(9, Colors.white, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 16),
              Text('Pemberitahuan Fitur Konser (Demo)', style: _display(22)),
              const SizedBox(height: 10),
              Text(
                'Fitur pemesanan tiket di halaman ini bersifat demo dan simulasi untuk keperluan pengujian skripsi. Seluruh daftar konser, jadwal, harga, serta transaksi yang tampil merupakan data fiktif dan tidak melibatkan pembayaran nyata.',
                style: _body(13, AppColors.homeSecondaryText),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(_demoNoticeSeenKey, true);
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                  },
                  style:
                      ElevatedButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: const StadiumBorder(),
                      ).copyWith(
                        backgroundBuilder:
                            AppDecorations.filledButtonBackground,
                      ),
                  child: const Text('Saya Mengerti'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadConcerts({bool forceRefresh = false}) async {
    final service = IndieConcertService.instance;
    final concerts = await service.fetchConcerts(forceRefresh: forceRefresh);
    debugPrint(
      'Concerts init: Supabase events=${service.lastSupabaseEventCount}',
    );
    if (!mounted) return;
    final upcoming =
        concerts
            .where(
              (event) => !_dateOnly(
                event.dateTime,
              ).isBefore(_dateOnly(DateTime.now())),
            )
            .toList()
          ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    setState(() {
      _concerts = List.unmodifiable(upcoming);
      _loading = false;
      _showAllUpcoming = true;
      _selectedDate = null;
      final initialDate = upcoming.isEmpty
          ? _dateOnly(DateTime.now())
          : upcoming.first.dateTime;
      _visibleMonth = DateTime(initialDate.year, initialDate.month);
    });
  }

  List<ConcertEvent> _filteredEvents() {
    final query = _search.text.trim().toLowerCase();
    return _upcomingEvents(_dateOnly(DateTime.now()))
        .where(
          (event) =>
              (_genre == 'Semua genre' || event.genre == _genre) &&
              (query.isEmpty ||
                  '${event.title} ${event.artist} ${event.venue} ${event.location} ${event.genre}'
                      .toLowerCase()
                      .contains(query)),
        )
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
  }

  List<ConcertEvent> _upcomingEvents([DateTime? today]) =>
      _concerts
          .where(
            (event) => !_dateOnly(
              event.dateTime,
            ).isBefore(today ?? _dateOnly(DateTime.now())),
          )
          .toList()
        ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  void _filtersChanged(VoidCallback update) {
    setState(() {
      update();
      final filtered = _filteredEvents();
      if (filtered.isNotEmpty &&
          (_selectedDate == null ||
              !filtered.any(
                (event) => _sameDay(event.dateTime, _selectedDate!),
              ))) {
        _selectedDate = _dateOnly(filtered.first.dateTime);
        _visibleMonth = DateTime(_selectedDate!.year, _selectedDate!.month);
      }
    });
  }

  Future<void> _handleRefresh() async {
    await Future.wait([
      LocalProfileStore().refresh(),
      DemoBookingStore().getBookings(),
      _loadConcerts(forceRefresh: true),
    ]);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final events = _filteredEvents();
    final selectedEvents =
        _showAllUpcoming
              ? events
              : _selectedDate == null
              ? <ConcertEvent>[]
              : events
                    .where((event) => _sameDay(event.dateTime, _selectedDate!))
                    .toList()
          ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: EditorialRefreshWrapper(
          onRefresh: _handleRefresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _Eyebrow('INDIE FREQUENCY  /  LIVE'),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            'KONSER\nMENDATANG/',
                            style: _display(42),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Info fitur konser demo',
                          onPressed: _showConcertDemoNotice,
                          icon: const Icon(Icons.info_outline_rounded),
                          color: AppColors.crimson,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Temui musisi independen di panggung dekatmu.',
                      style: _body(14, AppColors.homeSecondaryText),
                    ),
                    const SizedBox(height: 14),
                    if (events.any((event) => event.isDemoSchedule)) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Jadwal berlabel demo adalah contoh lokal, bukan pengumuman acara terverifikasi.',
                        style: _body(11, AppColors.homeSecondaryText),
                      ),
                    ],
                    const SizedBox(height: 18),
                    _ConcertSearch(
                      controller: _search,
                      onChanged: () => _filtersChanged(() {}),
                    ),
                    const SizedBox(height: 12),
                    if (_loading)
                      const CatalogLoadingState()
                    else if (_upcomingEvents().isEmpty)
                      const CatalogEmptyState(
                        title: 'Belum ada jadwal konser mendatang',
                      )
                    else
                      const SizedBox.shrink(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(
                          Icons.tune_rounded,
                          size: 18,
                          color: AppColors.homeAccent,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: AppDecorations.glossySecondaryButton(),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _genre,
                                isExpanded: true,
                                dropdownColor: AppColors.homeSurface,
                                borderRadius: BorderRadius.circular(18),
                                style: _body(13, AppColors.homePrimaryText),
                                items:
                                    [
                                          'Semua genre',
                                          ..._concerts
                                              .map((event) => event.genre)
                                              .where(
                                                (genre) =>
                                                    genre.trim().isNotEmpty,
                                              )
                                              .toSet(),
                                        ]
                                        .map(
                                          (genre) => DropdownMenuItem(
                                            value: genre,
                                            child: Text(genre),
                                          ),
                                        )
                                        .toList(),
                                onChanged: (value) => _filtersChanged(
                                  () => _genre = value ?? 'Semua genre',
                                ),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          '${events.length} acara',
                          style: _body(11, AppColors.homeSecondaryText),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        key: const ValueKey('concert-show-all-upcoming'),
                        onPressed: () => setState(() {
                          _showAllUpcoming = !_showAllUpcoming;
                          if (_showAllUpcoming) _selectedDate = null;
                          if (!_showAllUpcoming && _selectedDate == null) {
                            final upcoming = _upcomingEvents();
                            _selectedDate = upcoming.isEmpty
                                ? null
                                : _dateOnly(upcoming.first.dateTime);
                          }
                        }),
                        icon: Icon(
                          _showAllUpcoming
                              ? Icons.check_circle
                              : Icons.event_available_outlined,
                          size: 16,
                        ),
                        label: Text(
                          _showAllUpcoming
                              ? 'Lihat per tanggal'
                              : 'Lihat semua jadwal',
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _ConcertCalendar(
                      visibleMonth: _visibleMonth,
                      selectedDate: _selectedDate,
                      events: _upcomingEvents(),
                      onMonthChanged: (month) => setState(() {
                        _visibleMonth = DateTime(month.year, month.month);
                      }),
                      onDateSelected: (date) => setState(() {
                        _showAllUpcoming = false;
                        _selectedDate = date;
                      }),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _showAllUpcoming || _selectedDate == null
                                ? (_showAllUpcoming
                                      ? 'SEMUA KONSER MENDATANG'
                                      : 'KONSER BERIKUTNYA')
                                : 'KONSER ${_formatCalendarDate(_selectedDate!).toUpperCase()}',
                            style: _body(
                              12,
                              AppColors.homePrimaryText,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          '${selectedEvents.length} acara',
                          style: _body(11, AppColors.homeSecondaryText),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (selectedEvents.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 22),
                        child: Center(
                          child: Text(
                            _selectedDate == null
                                ? 'Belum ada konser mendatang.'
                                : _upcomingEvents().any(
                                    (event) => _sameDay(
                                      event.dateTime,
                                      _selectedDate!,
                                    ),
                                  )
                                ? 'Tidak ada konser yang cocok dengan filter.'
                                : 'Belum ada konser pada tanggal ini.',
                            textAlign: TextAlign.center,
                            style: _body(13, AppColors.homeSecondaryText),
                          ),
                        ),
                      ),
                  ]),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final event = selectedEvents[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ConcertListCard(
                        event: event,
                        onTap: () => context.push(
                          RouteNames.concertDetailsPath(event.id),
                        ),
                      ),
                    );
                  }, childCount: selectedEvents.length),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height:
                      MediaQuery.viewPaddingOf(context).bottom + 82 + 104 + 28,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConcertCalendar extends StatelessWidget {
  const _ConcertCalendar({
    required this.visibleMonth,
    required this.selectedDate,
    required this.events,
    required this.onMonthChanged,
    required this.onDateSelected,
  });

  final DateTime visibleMonth;
  final DateTime? selectedDate;
  final List<ConcertEvent> events;
  final ValueChanged<DateTime> onMonthChanged;
  final ValueChanged<DateTime> onDateSelected;

  static const _months = [
    'JANUARI',
    'FEBRUARI',
    'MARET',
    'APRIL',
    'MEI',
    'JUNI',
    'JULI',
    'AGUSTUS',
    'SEPTEMBER',
    'OKTOBER',
    'NOVEMBER',
    'DESEMBER',
  ];
  static const _weekdays = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(visibleMonth.year, visibleMonth.month);
    final daysInMonth = DateTime(
      visibleMonth.year,
      visibleMonth.month + 1,
      0,
    ).day;
    final leadingDays = firstDay.weekday - 1;
    final cellCount = leadingDays + daysInMonth;
    final rows = (cellCount / 7).ceil();
    final today = _dateOnly(DateTime.now());

    return Container(
      key: const ValueKey('concert-calendar'),
      padding: const EdgeInsets.all(12),
      decoration: _panel(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_months[visibleMonth.month - 1]} ${visibleMonth.year}',
                  style: _body(
                    13,
                    AppColors.homePrimaryText,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('concert-calendar-previous'),
                tooltip: 'Bulan sebelumnya',
                visualDensity: VisualDensity.compact,
                onPressed: () => onMonthChanged(
                  DateTime(visibleMonth.year, visibleMonth.month - 1),
                ),
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.homeSecondaryText,
                ),
                style:
                    IconButton.styleFrom(
                      foregroundColor: AppColors.homeSecondaryText,
                    ).copyWith(
                      backgroundBuilder:
                          AppDecorations.secondaryIconButtonBackground,
                    ),
              ),
              IconButton(
                key: const ValueKey('concert-calendar-next'),
                tooltip: 'Bulan berikutnya',
                visualDensity: VisualDensity.compact,
                onPressed: () => onMonthChanged(
                  DateTime(visibleMonth.year, visibleMonth.month + 1),
                ),
                icon: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.homeSecondaryText,
                ),
                style:
                    IconButton.styleFrom(
                      foregroundColor: AppColors.homeSecondaryText,
                    ).copyWith(
                      backgroundBuilder:
                          AppDecorations.secondaryIconButtonBackground,
                    ),
              ),
            ],
          ),
          Row(
            children: [
              for (final weekday in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      weekday,
                      style: _body(9, AppColors.homeSecondaryText),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: rows * 42,
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              itemCount: cellCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                childAspectRatio: 1.15,
              ),
              itemBuilder: (context, index) {
                final day = index - leadingDays + 1;
                if (day < 1 || day > daysInMonth) return const SizedBox();
                final date = DateTime(
                  visibleMonth.year,
                  visibleMonth.month,
                  day,
                );
                final isSelected =
                    selectedDate != null && _sameDay(date, selectedDate!);
                final isToday = _sameDay(date, today);
                final hasEvent = events.any(
                  (event) => _sameDay(event.dateTime, date),
                );
                final key = ValueKey('concert-calendar-day-${_dateKey(date)}');

                return Semantics(
                  key: key,
                  button: true,
                  selected: isSelected,
                  label:
                      '${_formatCalendarDate(date)}${hasEvent ? ', ada konser' : ''}${isToday ? ', hari ini' : ''}',
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => onDateSelected(date),
                      child: Container(
                        decoration:
                            AppDecorations.glossyCalendarDay(
                              selected: isSelected,
                            ).copyWith(
                              border: isToday
                                  ? Border.all(
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.homeAccent,
                                    )
                                  : null,
                            ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: _body(
                                11,
                                isSelected
                                    ? Colors.white
                                    : AppColors.homePrimaryText,
                                weight: isSelected || isToday
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: hasEvent
                                    ? (isSelected
                                          ? AppColors.homeBackground
                                          : AppColors.homeAccent)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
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
    );
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _sameDay(DateTime first, DateTime second) =>
    first.year == second.year &&
    first.month == second.month &&
    first.day == second.day;

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

String _formatCalendarDate(DateTime date) {
  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class ConcertDetailsScreen extends StatefulWidget {
  const ConcertDetailsScreen({required this.concertId, super.key});
  final String concertId;

  @override
  State<ConcertDetailsScreen> createState() => _ConcertDetailsScreenState();
}

class _ConcertDetailsScreenState extends State<ConcertDetailsScreen> {
  bool _followed = false;

  @override
  void initState() {
    super.initState();
    _loadFollowed();
  }

  Future<void> _loadFollowed() async {
    final event = concertById(widget.concertId);
    if (event == null) return;
    final followedArtists = await LocalProfileStore().loadFollowedArtistNames();
    if (!mounted) return;
    setState(() {
      _followed = followedArtists.contains(event.artist.trim().toLowerCase());
    });
  }

  Future<void> _toggleFollow(ConcertEvent event) async {
    if (!requireAuthPrompt(context)) return;
    final nextFollowed = !_followed;
    await LocalProfileStore().setArtistFollowed(
      event.artist,
      followed: nextFollowed,
    );
    if (mounted) {
      setState(() => _followed = nextFollowed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = concertById(widget.concertId);
    if (event == null) {
      return _UnknownConcert(onBack: () => context.pop());
    }
    final similarEvents = liveConcerts
        .where((item) => item.id != event.id && item.genre == event.genre)
        .toList();
    final similarArtists = liveConcerts
        .where(
          (item) => item.artist != event.artist && item.genre == event.genre,
        )
        .map((item) => item.artist)
        .toSet()
        .toList();
    final bottomClearance = MediaQuery.sizeOf(context).width < 680
        ? 112.0
        : 28.0;
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _appBar(context, 'DETAIL KONSER'),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            MediaQuery.of(context).padding.bottom + bottomClearance,
          ),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 1.05,
                child: ConcertEventPoster(event: event),
              ),
            ),
            const SizedBox(height: 18),
            _Eyebrow('KONSER \u00B7 ${event.genre.toUpperCase()}'),
            const SizedBox(height: 6),
            Text(event.title.toUpperCase(), style: _display(34)),
            if (event.isDemoSchedule) ...[
              const SizedBox(height: 6),
              Text(
                'CONTOH JADWAL DEMO · KONFIRMASI KE PENYELENGGARA',
                style: _body(10, AppColors.crimson, weight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    event.artist,
                    style: _body(
                      16,
                      AppColors.homeAccent,
                      weight: FontWeight.w700,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('concert-follow-artist'),
                  onPressed: () => _toggleFollow(event),
                  icon: Icon(_followed ? Icons.check : Icons.add, size: 18),
                  label: Text(_followed ? 'MENGIKUTI' : 'IKUTI'),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _EventInfo(
              icon: Icons.calendar_month_outlined,
              title: event.dateLabel.split('\u00B7').first.trim(),
              detail:
                  'Pintu ${event.doorsOpen ?? 'belum tersedia'} | Mulai ${TimeOfDay.fromDateTime(event.dateTime).format(context)}',
            ),
            _EventInfo(
              icon: Icons.people_alt_outlined,
              title: 'Batas usia',
              detail: event.ageLimit ?? 'Belum tersedia',
            ),
            _EventInfo(
              icon: Icons.location_on_outlined,
              title: event.venue,
              detail: event.location,
            ),
            _EventInfo(
              icon: Icons.confirmation_number_outlined,
              title: event.hasTicketPrice
                  ? 'Tiket mulai ${formatRupiah(event.price)}'
                  : 'Harga sumber belum tersedia',
              detail: event.hasTicketPrice
                  ? 'Harga per tiket pada data acara'
                  : 'Checkout demo memakai harga contoh ${formatRupiah(event.effectiveDemoPrice)}; bukan harga dari penyelenggara.',
            ),
            const SizedBox(height: 18),
            Text(
              'Tentang acara',
              style: _body(
                16,
                AppColors.homePrimaryText,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              event.description ?? 'Deskripsi acara belum tersedia.',
              style: _body(13, AppColors.homeSecondaryText),
            ),
            const SizedBox(height: 20),
            Text(
              'TENTANG ARTIS',
              style: _body(
                14,
                AppColors.homePrimaryText,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              event.artistDescription ??
                  'Deskripsi artis belum tersedia di data acara.',
              style: _body(13, AppColors.homeSecondaryText),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => context.push(
                  '${RouteNames.artistDetails}?name=${Uri.encodeQueryComponent(event.artist)}&genre=${Uri.encodeQueryComponent(event.genre)}',
                ),
                child: const Text('LIHAT PROFIL ARTIS'),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'KONSER SERUPA',
              style: _body(
                14,
                AppColors.homePrimaryText,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            if (similarEvents.isEmpty)
              Text(
                'Belum ada konser serupa pada katalog lokal.',
                style: _body(12, AppColors.homeSecondaryText),
              )
            else
              ...similarEvents.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ConcertListCard(
                    event: item,
                    onTap: () =>
                        context.push(RouteNames.concertDetailsPath(item.id)),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'ARTIS SERUPA',
              style: _body(
                14,
                AppColors.homePrimaryText,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            if (similarArtists.isEmpty)
              Text(
                'Belum ada artis bergenre serupa pada katalog lokal.',
                style: _body(12, AppColors.homeSecondaryText),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final artist in similarArtists)
                    ActionChip(
                      label: Text(artist),
                      backgroundColor: AppColors.homeSurface,
                      side: const BorderSide(color: Color(0xBFFFFFFF)),
                      elevation: 1,
                      pressElevation: 2,
                      shape: const StadiumBorder(),
                      onPressed: () => context.push(
                        '${RouteNames.artistDetails}?name=${Uri.encodeQueryComponent(artist)}&genre=${Uri.encodeQueryComponent(event.genre)}',
                      ),
                    ),
                ],
              ),
            const SizedBox(height: 22),
            _PrimaryButton(
              key: const ValueKey('concert-buy-ticket'),
              label:
                  'PILIH TIKET  \u00B7  ${formatRupiah(event.effectiveDemoPrice)}${event.hasTicketPrice ? '' : ' (DEMO)'}',
              onTap: () {
                if (!requireAuthPrompt(
                  context,
                  redirectTo: RouteNames.ticketSelectionPath(event.id),
                )) {
                  return;
                }
                context.push(RouteNames.ticketSelectionPath(event.id));
              },
            ),
          ],
        ),
      ),
    );
  }
}

class TicketSelectionScreen extends StatefulWidget {
  const TicketSelectionScreen({required this.concertId, super.key});
  final String concertId;
  @override
  State<TicketSelectionScreen> createState() => _TicketSelectionScreenState();
}

class _TicketSelectionScreenState extends State<TicketSelectionScreen> {
  int _count = 1;
  ConcertBookingMode _mode = ConcertBookingMode.perorangan;
  static const _ticketType = 'regular';

  @override
  Widget build(BuildContext context) {
    final event = concertById(widget.concertId);
    if (event == null) return _UnknownConcert(onBack: () => context.pop());
    final maxCount = event.maxTicketsPerUser.clamp(2, 5);
    final subtotal = event.effectiveDemoPrice * _count;
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _appBar(context, 'PILIH TIKET'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _Eyebrow('PILIH JENIS DAN JUMLAH TIKET'),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SizedBox(
                height: 138,
                child: Stack(
                  fit: StackFit.passthrough,
                  children: [
                    ConcertEventPoster(event: event),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x33181615), Color(0xD9181615)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'GIG  /  ${event.genre.toUpperCase()}',
                            style: _body(
                              10,
                              AppColors.lightSurface,
                              weight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            event.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.oswald(
                              color: AppColors.lightSurface,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${event.dateLabel}  \u00B7  ${event.venue}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _body(11, AppColors.lightSurface),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            const _Eyebrow('PILIH MODE PEMESANAN'),
            const SizedBox(height: 8),
            RadioGroup<ConcertBookingMode>(
              groupValue: _mode,
              onChanged: (value) => setState(() {
                _mode = value!;
                _count = value == ConcertBookingMode.perorangan ? 1 : 2;
              }),
              child: Column(
                children: [
                  for (final mode in ConcertBookingMode.values)
                    Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      decoration: BoxDecoration(
                        color: _mode == mode
                            ? const Color(0xFFFFF8F7)
                            : const Color(0xFFFFFDF9),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _mode == mode
                              ? AppColors.crimson.withValues(alpha: .55)
                              : AppColors.homeBorder,
                          width: 1,
                        ),
                      ),
                      child: RadioListTile<ConcertBookingMode>(
                        value: mode,
                        dense: true,
                        visualDensity: const VisualDensity(
                          horizontal: -2,
                          vertical: -2,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 5,
                        ),
                        title: Text(
                          mode == ConcertBookingMode.perorangan
                              ? 'Perorangan · 1 Tiket'
                              : 'Rombongan / Kolektif · 2–$maxCount Tiket',
                          style: _body(
                            14,
                            AppColors.homePrimaryText,
                            weight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          mode == ConcertBookingMode.perorangan
                              ? '1 QR individu'
                              : 'Semua tiket dan kursi terikat dalam 1 QR Bundle Non-Splittable. Masuk bersama Lead Booker.',
                          style: _body(
                            12,
                            const Color(0xFF6B6363),
                          ).copyWith(height: 1.3),
                        ),
                        activeColor: AppColors.crimson,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF9),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.crimson.withValues(alpha: .65),
                  width: 1.2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x12C42537),
                    blurRadius: 10,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'REGULER',
                              style: _body(
                                13,
                                AppColors.red800,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Tiket masuk umum',
                              style: _body(11, AppColors.homeSecondaryText),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        event.hasTicketPrice
                            ? formatRupiah(event.price)
                            : 'Belum tersedia',
                        style: _body(
                          15,
                          AppColors.ink950,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.crimson,
                        size: 19,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: AppColors.homeBorder),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Jumlah tiket',
                          style: _body(13, AppColors.homePrimaryText),
                        ),
                      ),
                      if (_mode == ConcertBookingMode.rombongan)
                        IconButton(
                          tooltip: 'Kurangi jumlah tiket',
                          style:
                              IconButton.styleFrom(
                                backgroundColor: _count > 1
                                    ? AppColors.homeAccent
                                    : AppColors.homeRaisedSurface,
                                foregroundColor: _count > 1
                                    ? Colors.white
                                    : AppColors.homeSecondaryText,
                                disabledBackgroundColor:
                                    AppColors.homeRaisedSurface,
                                disabledForegroundColor:
                                    AppColors.homeSecondaryText,
                              ).copyWith(
                                backgroundBuilder:
                                    AppDecorations.metallicIconButtonBackground,
                              ),
                          onPressed: _count > 1
                              ? () => setState(() => _count--)
                              : null,
                          icon: const Icon(Icons.remove, size: 17),
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          padding: EdgeInsets.zero,
                        ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Text(
                          '$_count',
                          style: _body(
                            15,
                            AppColors.homePrimaryText,
                            weight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (_mode == ConcertBookingMode.rombongan)
                        IconButton(
                          tooltip: 'Tambah jumlah tiket',
                          style:
                              IconButton.styleFrom(
                                backgroundColor: _count < maxCount
                                    ? AppColors.homeAccent
                                    : AppColors.homeRaisedSurface,
                                foregroundColor: _count < maxCount
                                    ? Colors.white
                                    : AppColors.homeSecondaryText,
                                disabledBackgroundColor:
                                    AppColors.homeRaisedSurface,
                                disabledForegroundColor:
                                    AppColors.homeSecondaryText,
                              ).copyWith(
                                backgroundBuilder:
                                    AppDecorations.metallicIconButtonBackground,
                              ),
                          onPressed: _count < maxCount
                              ? () => setState(() => _count++)
                              : null,
                          icon: const Icon(Icons.add, size: 17),
                          constraints: const BoxConstraints.tightFor(
                            width: 34,
                            height: 34,
                          ),
                          padding: EdgeInsets.zero,
                        ),
                    ],
                  ),
                  Text(
                    _mode == ConcertBookingMode.perorangan
                        ? 'Perorangan selalu 1 tiket dengan 1 QR individu.'
                        : 'Pilih 2 sampai $maxCount tiket. Semua kursi masuk bersama dalam satu QR bundle.',
                    style: _body(11, AppColors.homeSecondaryText),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            const SizedBox(height: 8),
            Text(
              'Biaya layanan  Rp0',
              style: _body(12, AppColors.homeSecondaryText),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.06),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  offset: const Offset(0, 6),
                  blurRadius: 16,
                  color: Colors.black.withValues(alpha: 0.06),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'SUBTOTAL',
                        style: TextStyle(
                          color: Color(0xFF756C65),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .8,
                        ),
                      ),
                      Text(
                        formatRupiah(subtotal),
                        style: GoogleFonts.oswald(
                          color: const Color(0xFF181615),
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFC42537),
                    foregroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    minimumSize: const Size(0, 42),
                  ),
                  onPressed: () {
                    if (!requireAuthPrompt(
                      context,
                      redirectTo: RouteNames.ticketSelectionPath(event.id),
                    )) {
                      return;
                    }
                    context.push(
                      RouteNames.orderSummaryPath(
                        event.id,
                        _count,
                        _ticketType,
                      ),
                    );
                  },
                  child: const Text(
                    'LANJUTKAN',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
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

class _ConcertListCard extends StatelessWidget {
  const _ConcertListCard({required this.event, required this.onTap});
  final ConcertEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppPressScale(
    child: Container(
      decoration: AppDecorations.glossyConcertCard(radius: 20),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('concert-event-${event.id}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 68,
                  height: 78,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFFFBE8E9), Color(0xFFF2DADD)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x99FFFFFF)),
                    boxShadow: AppDecorations.glossyActionShadow,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${event.dateTime.day}',
                        style: _display(
                          30,
                        ).copyWith(color: AppColors.homeAccent, height: 1),
                      ),
                      Text(
                        _monthShort(event.dateTime.month).toUpperCase(),
                        style: _body(
                          10,
                          AppColors.homeAccent,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Container(width: 1, height: 76, color: AppColors.homeBorder),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _display(21),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 15,
                            color: AppColors.homeSecondaryText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${event.venue} · ${event.artist}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _body(11, AppColors.homeSecondaryText),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 6,
                        runSpacing: 5,
                        children: [
                          _ticketTag(event.genre),
                          _ticketTag(
                            event.isDemoSchedule
                                ? 'DEMO'
                                : event.hasTicketPrice
                                ? 'MULAI ${formatRupiah(event.price)}'
                                : 'INFO TIKET',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: AppDecorations.glossySecondaryButton(radius: 999),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.homeAccent,
                    size: 18,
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

String _monthShort(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
][month - 1];

Widget _ticketTag(String label) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
  decoration: AppDecorations.glossySecondaryButton(radius: 999),
  child: Text(
    label,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: _body(9, AppColors.homeAccent, weight: FontWeight.w700),
  ),
);

class _ConcertSearch extends StatelessWidget {
  const _ConcertSearch({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => AppSearchField(
    inputKey: const ValueKey('concert-search'),
    controller: controller,
    hintText: 'Cari artis, venue, atau genre',
    onChanged: (_) => onChanged(),
    onClear: () {
      controller.clear();
      onChanged();
    },
  );
}

class _EventInfo extends StatelessWidget {
  const _EventInfo({
    required this.icon,
    required this.title,
    required this.detail,
  });
  final IconData icon;
  final String title, detail;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      children: [
        Icon(icon, color: AppColors.homeAccent, size: 21),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: _body(
                  13,
                  AppColors.homePrimaryText,
                  weight: FontWeight.w600,
                ),
              ),
              Text(detail, style: _body(11, AppColors.homeSecondaryText)),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => AppPressScale(
    enabled: onTap != null,
    child: Container(
      decoration: AppDecorations.metallicButton(radius: 12),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 54,
            child: Center(
              child: Text(
                label,
                style: _body(13, Colors.white, weight: FontWeight.w700),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: _body(10, AppColors.homeAccent, weight: FontWeight.w700),
  );
}

class _UnknownConcert extends StatelessWidget {
  const _UnknownConcert({required this.onBack});
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: _appBar(context, 'KONSER'),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Konser tidak ditemukan.',
            style: _body(14, AppColors.homePrimaryText),
          ),
          TextButton(onPressed: onBack, child: const Text('Kembali')),
        ],
      ),
    ),
  );
}

AppBar _appBar(BuildContext context, String title) => AppBar(
  backgroundColor: AppColors.homeBackground,
  foregroundColor: AppColors.homePrimaryText,
  title: Text(
    title,
    style: _body(13, AppColors.homePrimaryText, weight: FontWeight.w700),
  ),
  leading: AppPressScale(
    child: IconButton(
      onPressed: () => context.pop(),
      icon: const Icon(Icons.arrow_back_rounded),
      tooltip: 'Kembali',
      style: IconButton.styleFrom(foregroundColor: AppColors.homePrimaryText)
          .copyWith(
            backgroundBuilder: AppDecorations.secondaryIconButtonBackground,
          ),
    ),
  ),
);

BoxDecoration _panel() => AppDecorations.glossyConcertCard(radius: 12);
TextStyle _display(double size) => GoogleFonts.oswald(
  fontSize: size,
  height: 1.04,
  fontWeight: FontWeight.w600,
  color: AppColors.homePrimaryText,
);
TextStyle _body(
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
}) =>
    GoogleFonts.spaceGrotesk(fontSize: size, color: color, fontWeight: weight);
