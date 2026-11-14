import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/motion/app_motion.dart';
import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../data/concert_demo_data.dart';
import '../data/demo_booking_store.dart';

class ConcertsScreen extends StatefulWidget {
  const ConcertsScreen({super.key});

  @override
  State<ConcertsScreen> createState() => _ConcertsScreenState();
}

class _ConcertsScreenState extends State<ConcertsScreen> {
  final _search = TextEditingController();
  String _genre = 'Semua genre';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final events = demoConcerts
        .where(
          (event) =>
              (_genre == 'Semua genre' || event.genre == _genre) &&
              (query.isEmpty ||
                  '${event.title} ${event.artist} ${event.venue} ${event.location} ${event.genre}'
                      .toLowerCase()
                      .contains(query)),
        )
        .toList();
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _Eyebrow('INDIE FREQUENCY  /  LIVE'),
                  const SizedBox(height: 8),
                  Text('KONSER\nMENDATANG/', style: _display(42)),
                  const SizedBox(height: 8),
                  Text(
                    'Temui musisi independen di panggung dekatmu.',
                    style: _body(14, AppColors.homeSecondaryText),
                  ),
                  const SizedBox(height: 18),
                  _ConcertSearch(
                    controller: _search,
                    onChanged: () => setState(() {}),
                  ),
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
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _genre,
                            isExpanded: true,
                            dropdownColor: AppColors.homeSurface,
                            style: _body(13, AppColors.homePrimaryText),
                            items:
                                const [
                                      'Semua genre',
                                      'Psych Rock',
                                      'Alternative Folk',
                                      'Indie Pop',
                                    ]
                                    .map(
                                      (genre) => DropdownMenuItem(
                                        value: genre,
                                        child: Text(genre),
                                      ),
                                    )
                                    .toList(),
                            onChanged: (value) =>
                                setState(() => _genre = value ?? 'Semua genre'),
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
                  if (events.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 35),
                      child: Center(
                        child: Text(
                          'Tidak ada konser yang cocok.',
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
                  final event = events[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _ConcertListCard(
                      event: event,
                      onTap: () =>
                          context.push(RouteNames.concertDetailsPath(event.id)),
                    ),
                  );
                }, childCount: events.length),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
          ],
        ),
      ),
    );
  }
}

class ConcertDetailsScreen extends StatelessWidget {
  const ConcertDetailsScreen({required this.concertId, super.key});
  final String concertId;

  @override
  Widget build(BuildContext context) {
    final event = concertById(concertId);
    if (event == null) return _UnknownConcert(onBack: () => context.pop());
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _appBar(context, 'DETAIL KONSER'),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AspectRatio(
                aspectRatio: 1.05,
                child: Image.asset(event.artwork, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 18),
            _Eyebrow('ACARA DEMO  ·  ${event.genre.toUpperCase()}'),
            const SizedBox(height: 6),
            Text(event.title.toUpperCase(), style: _display(34)),
            const SizedBox(height: 6),
            Text(
              event.artist,
              style: _body(16, AppColors.homeAccent, weight: FontWeight.w700),
            ),
            const SizedBox(height: 20),
            _EventInfo(
              icon: Icons.calendar_month_outlined,
              title: event.dateLabel,
              detail: 'Waktu setempat',
            ),
            _EventInfo(
              icon: Icons.location_on_outlined,
              title: event.venue,
              detail: event.location,
            ),
            _EventInfo(
              icon: Icons.confirmation_number_outlined,
              title: 'Tiket mulai ${formatRupiah(event.price)}',
              detail: 'Harga contoh untuk alur demonstrasi',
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
              'Informasi acara lokal untuk demonstrasi Indie Frequency. Detail ini bukan penawaran tiket atau ketersediaan acara nyata.',
              style: _body(13, AppColors.homeSecondaryText),
            ),
            const SizedBox(height: 22),
            _PrimaryButton(
              key: const ValueKey('concert-buy-ticket'),
              label: 'PILIH TIKET  ·  ${formatRupiah(event.price)}',
              onTap: () =>
                  context.push(RouteNames.ticketSelectionPath(event.id)),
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
  bool _saving = false;
  bool _saved = false;

  Future<void> _simulateBooking(ConcertEvent event) async {
    setState(() => _saving = true);
    await DemoBookingStore().addBooking(event.id);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final event = concertById(widget.concertId);
    if (event == null) return _UnknownConcert(onBack: () => context.pop());
    final total = event.price * _count;
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: _appBar(context, 'PILIH TIKET'),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _Eyebrow('SIMULASI LOKAL  ·  BUKAN PEMBELIAN NYATA'),
            const SizedBox(height: 8),
            Text(event.title, style: _display(30)),
            const SizedBox(height: 4),
            Text(
              '${event.dateLabel}\n${event.venue} · ${event.location}',
              style: _body(13, AppColors.homeSecondaryText),
            ),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _panel(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TIKET REGULER',
                          style: _body(
                            12,
                            AppColors.homePrimaryText,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Masuk umum · harga contoh',
                          style: _body(11, AppColors.homeSecondaryText),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    formatRupiah(event.price),
                    style: _body(
                      14,
                      AppColors.homeAccent,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton(
                    onPressed: _count > 1
                        ? () => setState(() => _count--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '$_count',
                    style: _body(
                      14,
                      AppColors.homePrimaryText,
                      weight: FontWeight.w700,
                    ),
                  ),
                  IconButton(
                    onPressed: _count < 5
                        ? () => setState(() => _count++)
                        : null,
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: AppColors.homeAccent,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: _panel(),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total simulasi',
                      style: _body(14, AppColors.homePrimaryText),
                    ),
                  ),
                  Text(
                    formatRupiah(total),
                    style: _body(
                      16,
                      AppColors.homeAccent,
                      weight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_saved)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: _panel(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SIMULASI BERHASIL',
                      style: _body(
                        14,
                        AppColors.homeAccent,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Tersimpan di daftar demo lokal. Ini bukan pembelian dan tidak berlaku sebagai tiket.',
                      style: _body(12, AppColors.homeSecondaryText),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => context.go(RouteNames.myTickets),
                      child: const Text('BUKA TIKET SAYA'),
                    ),
                  ],
                ),
              )
            else ...[
              Text(
                'Tidak ada pembayaran yang diproses. Tombol berikut hanya menyimpan simulasi booking lokal agar alur dapat didemonstrasikan.',
                style: _body(12, AppColors.homeSecondaryText),
              ),
              const SizedBox(height: 16),
              _PrimaryButton(
                label: _saving ? 'MENYIMPAN…' : 'SIMULASIKAN BOOKING DEMO',
                onTap: _saving ? null : () => _simulateBooking(event),
              ),
            ],
          ],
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
    child: Material(
      color: AppColors.homeSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.homeBorder),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(12),
              ),
              child: Image.asset(
                event.artwork,
                width: 116,
                height: 160,
                fit: BoxFit.cover,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Eyebrow(event.dateLabel),
                    const SizedBox(height: 7),
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _body(
                        16,
                        AppColors.homePrimaryText,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '${event.venue} · ${event.location}',
                      maxLines: 2,
                      style: _body(11, AppColors.homeSecondaryText),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Mulai ${formatRupiah(event.price)}',
                      style: _body(
                        12,
                        AppColors.homeAccent,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          'DETAIL ACARA',
                          style: _body(
                            10,
                            AppColors.homeAccent,
                            weight: FontWeight.w700,
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: AppColors.homeAccent,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ConcertSearch extends StatelessWidget {
  const _ConcertSearch({required this.controller, required this.onChanged});
  final TextEditingController controller;
  final VoidCallback onChanged;
  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: Row(
      children: [
        const Icon(Icons.search, color: AppColors.homeSecondaryText),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            key: const ValueKey('concert-search'),
            controller: controller,
            onChanged: (_) => onChanged(),
            style: _body(13, AppColors.homePrimaryText),
            decoration: InputDecoration(
              hintText: 'Cari artis, venue, atau genre',
              hintStyle: _body(12, AppColors.homeSecondaryText),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (controller.text.isNotEmpty)
          IconButton(
            onPressed: () {
              controller.clear();
              onChanged();
            },
            icon: const Icon(
              Icons.close,
              size: 18,
              color: AppColors.homeSecondaryText,
            ),
            tooltip: 'Hapus pencarian',
          ),
      ],
    ),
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
    child: Material(
      color: AppColors.homeAccent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 54,
          child: Center(
            child: Text(
              label,
              style: _body(
                13,
                AppColors.homeBackground,
                weight: FontWeight.w700,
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
    ),
  ),
);

BoxDecoration _panel() => BoxDecoration(
  color: AppColors.homeSurface,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: AppColors.homeBorder),
);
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
