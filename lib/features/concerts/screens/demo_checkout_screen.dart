import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/router_names.dart';
import '../../../core/auth/auth_gate.dart';
import '../../../core/supabase/supabase_service.dart';
import '../../../shared/widgets/app_feedback_popup.dart';
import '../../profile/ticket_navigation.dart';
import '../data/concert_demo_data.dart';
import '../data/demo_booking_store.dart';
import '../data/concert_ticketing.dart';
import '../widgets/slider_puzzle_captcha.dart';
import '../widgets/turnstile_challenge.dart';

class DemoOrderSummaryScreen extends StatelessWidget {
  const DemoOrderSummaryScreen({
    required this.concertId,
    required this.quantity,
    required this.ticketType,
    super.key,
  });

  final String concertId;
  final int quantity;
  final String ticketType;

  @override
  Widget build(BuildContext context) {
    final event = concertById(concertId);
    if (event == null) return const _MissingEventScreen();
    final count = quantity.clamp(1, 5);
    final unitPrice = event.effectiveDemoPrice;
    final total = count * unitPrice;
    final user = SupabaseService.currentUser;
    final attendeeName =
        user?.userMetadata?['display_name'] as String? ??
        'Pengguna Indie Frequency';
    return _CheckoutFrame(
      title: 'RINGKASAN PESANAN',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _receiptSurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _receiptBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'INDIE FREQUENCY  /  PESANAN GIG',
                        style: _eyebrow,
                      ),
                      const SizedBox(height: 10),
                      Text(event.title, style: _heading),
                      const SizedBox(height: 4),
                      Text(
                        '${event.artist} \u00B7 ${event.venue}',
                        style: _body,
                      ),
                      Text(
                        '${_formatDate(event.dateTime)} \u00B7 ${_formatTime(event.dateTime)}',
                        style: _body,
                      ),
                      const SizedBox(height: 18),
                      const _DashedRule(),
                      const SizedBox(height: 12),
                      _SummaryRow(
                        label: 'Kategori',
                        value: _ticketTypeLabel(ticketType),
                      ),
                      _SummaryRow(label: 'Jumlah', value: '$count tiket'),
                      _SummaryRow(
                        label: 'Harga satuan',
                        value: formatRupiah(unitPrice),
                      ),
                      _SummaryRow(
                        label: 'Subtotal',
                        value: formatRupiah(total),
                      ),
                      const _SummaryRow(label: 'Biaya layanan', value: 'Rp0'),
                      const SizedBox(height: 8),
                      const _DashedRule(),
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: 'TOTAL',
                        value: formatRupiah(total),
                        strong: true,
                      ),
                      const SizedBox(height: 14),
                      const _DashedRule(),
                      const SizedBox(height: 12),
                      const Text('DATA PEMESAN', style: _eyebrow),
                      const SizedBox(height: 5),
                      Text(attendeeName, style: _receiptBody),
                      Text(
                        user?.email ?? 'Email akun tidak tersedia',
                        style: _receiptBody,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  event.hasTicketPrice
                      ? 'Ringkasan ini hanya untuk demo lokal. Biaya layanan saat ini Rp0.'
                      : 'Harga contoh demo ${formatRupiah(unitPrice)} karena sumber acara tidak mencantumkan harga. Bukan harga penyelenggara. Biaya layanan Rp0.',
                  style: _body,
                ),
              ],
            ),
          ),
          FilledButton(
            style: _checkoutPrimaryButton,
            onPressed: () {
              if (!requireAuthPrompt(context)) return;
              context.push(
                RouteNames.demoPaymentPath(event.id, count, ticketType),
              );
            },
            child: const Text('LANJUT KE PEMBAYARAN'),
          ),
        ],
      ),
    );
  }
}

class DemoPaymentScreen extends StatefulWidget {
  const DemoPaymentScreen({
    required this.concertId,
    required this.quantity,
    required this.ticketType,
    super.key,
  });

  final String concertId;
  final int quantity;
  final String ticketType;

  @override
  State<DemoPaymentScreen> createState() => _DemoPaymentScreenState();
}

class _DemoPaymentScreenState extends State<DemoPaymentScreen> {
  String _paymentMethod = 'ewallet';
  bool _paying = false;

  Future<void> _pay(ConcertEvent event, int quantity) async {
    if (!requireAuthPrompt(context)) return;
    final challengeToken = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const TicketHumanVerificationDialog(),
    );
    if (challengeToken == null || challengeToken.isEmpty || !mounted) return;
    setState(() => _paying = true);
    try {
      final booking = await ConcertTicketingService().createBooking(
        concertId: event.id,
        ticketType: widget.ticketType,
        quantity: quantity,
        unitPrice: event.effectiveDemoPrice,
        paymentMethod: _paymentMethod,
        challengeToken: challengeToken,
        bookingMode: quantity == 1
            ? ConcertBookingMode.perorangan
            : ConcertBookingMode.rombongan,
        userId: SupabaseService.currentUser?.id ?? '',
        leadBookerName:
            SupabaseService.currentUser?.userMetadata?['display_name']
                as String? ??
            'Pengguna Indie Frequency',
        maxTicketsPerUser: event.maxTicketsPerUser,
        concertTitle: event.title,
        artistName: event.artist,
        venue: event.venue,
        concertDateTime: event.dateTime,
      );
      if (!mounted) return;
      context.push(RouteNames.paymentResultPath(event.id, booking.id));
    } catch (error) {
      if (!mounted) return;
      setState(() => _paying = false);
      AppFeedbackPopup.error(
        context,
        title: 'Pesanan Gagal',
        message: error is ConcertTicketLockException
            ? error.message
            : 'Pesanan tidak dapat disimpan. Silakan coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = concertById(widget.concertId);
    if (event == null) return const _MissingEventScreen();
    final count = widget.quantity.clamp(1, 5);
    final total = event.effectiveDemoPrice * count;
    return _CheckoutFrame(
      title: 'PEMBAYARAN',
      child: ListView(
        children: [
          Text(event.title, style: _heading),
          const SizedBox(height: 4),
          Text(
            '${_ticketTypeLabel(widget.ticketType)} \u00B7 $count tiket',
            style: _body,
          ),
          const SizedBox(height: 18),
          const Text('METODE PEMBAYARAN', style: _eyebrow),
          const SizedBox(height: 8),
          for (final option in const [
            (
              'qris',
              'QRIS Instan',
              Icons.qr_code_2_rounded,
              'Metode pembayaran demo',
            ),
            (
              'virtual_account',
              'Virtual Account',
              Icons.account_balance_outlined,
              'Pembayaran via bank (demo)',
            ),
            (
              'ewallet',
              'E-Wallet',
              Icons.account_balance_wallet_outlined,
              'Dompet digital (demo)',
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() => _paymentMethod = option.$1),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _paymentMethod == option.$1
                          ? _receiptCrimson.withValues(alpha: .07)
                          : _receiptSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _paymentMethod == option.$1
                            ? _receiptCrimson
                            : _receiptBorder,
                        width: _paymentMethod == option.$1 ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: _receiptCrimson.withValues(alpha: .09),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: Icon(option.$3, color: _receiptCrimson),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(option.$2, style: _receiptHeading),
                              Text(option.$4, style: _receiptBody),
                            ],
                          ),
                        ),
                        Icon(
                          _paymentMethod == option.$1
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: _paymentMethod == option.$1
                              ? _receiptCrimson
                              : _receiptMuted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _receiptSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _receiptBorder),
            ),
            child: _SummaryRow(
              label: 'TOTAL PEMESANAN',
              value: formatRupiah(total),
              strong: true,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Pilihan dompet digital ini hanya demo lokal. Tidak ada transaksi finansial yang diproses; pesanan dicatat di perangkat ini dan belum berlaku sebagai tiket.',
            style: _body,
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: _checkoutPrimaryButton,
            onPressed: _paying ? null : () => _pay(event, count),
            child: Text(_paying ? 'MENYIMPAN PESANAN...' : 'BAYAR'),
          ),
        ],
      ),
    );
  }
}

class TicketHumanVerificationDialog extends StatefulWidget {
  const TicketHumanVerificationDialog({
    this.initialTargetOffsetX,
    this.now,
    super.key,
  });

  final double? initialTargetOffsetX;
  final DateTime Function()? now;

  @override
  State<TicketHumanVerificationDialog> createState() =>
      _HumanVerificationDialogState();
}

class _HumanVerificationDialogState
    extends State<TicketHumanVerificationDialog> {
  String? _challengeToken;
  static const _turnstileSiteKey = String.fromEnvironment('TURNSTILE_SITE_KEY');

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Verifikasi keamanan'),
    content: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 320),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (kIsWeb && _turnstileSiteKey.isNotEmpty) ...[
              const Text('Selesaikan verifikasi Cloudflare Turnstile.'),
              const SizedBox(height: 12),
              TurnstileChallenge(
                siteKey: _turnstileSiteKey,
                onVerified: (token) => setState(() {
                  _challengeToken = token.isNotEmpty ? token : null;
                }),
              ),
            ] else ...[
              const Text(
                'Geser potongan puzzle ke slot target untuk memastikan Anda bukan bot.',
              ),
              const SizedBox(height: 12),
              SliderPuzzleCaptcha(
                key: const ValueKey('ticket-slider-puzzle-captcha'),
                initialTargetOffsetX: widget.initialTargetOffsetX,
                now: widget.now,
                onVerified: (token) => setState(() => _challengeToken = token),
              ),
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
      FilledButton(
        key: const ValueKey('ticket-issue-confirm'),
        onPressed: _challengeToken != null
            ? () => Navigator.pop(context, _challengeToken)
            : null,
        child: const Text('Konfirmasi & Terbitkan Tiket'),
      ),
    ],
  );
}

class DemoPaymentResultScreen extends StatelessWidget {
  const DemoPaymentResultScreen({required this.bookingId, super.key});
  final String bookingId;

  @override
  Widget build(BuildContext context) => FutureBuilder<ConcertBooking?>(
    future: DemoBookingStore().getBooking(bookingId),
    builder: (context, snapshot) {
      final booking = snapshot.data;
      final event = booking == null ? null : concertById(booking.concertId);
      return _CheckoutFrame(
        title: 'HASIL PEMBAYARAN',
        child: snapshot.connectionState != ConnectionState.done
            ? const Center(
                child: CircularProgressIndicator(color: _receiptCrimson),
              )
            : event == null || booking == null
            ? const _MissingEventScreen()
            : ListView(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: _receiptSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _receiptBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _receiptCrimson.withValues(alpha: .09),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'PESANAN DEMO TERSIMPAN',
                                  style: _eyebrow,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(event.title, style: _ticketHeading),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _TicketMeta(
                                      label: 'VENUE',
                                      value: event.venue,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _TicketMeta(
                                      label: 'TANGGAL',
                                      value: _formatDate(event.dateTime),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _TicketMeta(
                                      label: 'ARTIS',
                                      value: event.artist,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _TicketMeta(
                                      label: 'WAKTU',
                                      value: _formatTime(event.dateTime),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            _PerforationNotch(),
                            const Expanded(child: _DashedRule()),
                            _PerforationNotch(right: true),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                          child: Column(
                            children: [
                              const Text('KODE PESANAN', style: _eyebrow),
                              const SizedBox(height: 4),
                              Text(
                                _displayBookingCode(booking.id),
                                style: _bookingCodeStyle,
                              ),
                              const SizedBox(height: 14),
                              Container(
                                height: 58,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _receiptPaper,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: CustomPaint(
                                  painter: _DemoBarcodePainter(booking.id),
                                  size: Size.infinite,
                                ),
                              ),
                              const SizedBox(height: 14),
                              _SummaryRow(
                                label: '${booking.quantity} tiket Reguler',
                                value: formatRupiah(booking.total),
                                strong: true,
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'Belum diverifikasi. Kode ini bukan tiket masuk dan tidak membuktikan pembayaran.',
                                textAlign: TextAlign.center,
                                style: _body,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    style: _checkoutPrimaryButton,
                    onPressed: () => openMyTickets(context),
                    child: const Text('LIHAT TIKET SAYA'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => context.go(RouteNames.home),
                    child: const Text('KEMBALI KE BERANDA'),
                  ),
                ],
              ),
      );
    },
  );
}

class _CheckoutFrame extends StatelessWidget {
  const _CheckoutFrame({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _receiptPaper,
    appBar: AppBar(
      title: Text(
        title,
        style: const TextStyle(color: _receiptInk, fontSize: 15),
      ),
      backgroundColor: _receiptPaper,
      foregroundColor: _receiptInk,
      iconTheme: const IconThemeData(color: _receiptInk),
    ),
    body: SafeArea(
      child: Padding(padding: const EdgeInsets.all(20), child: child),
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.strong = false,
  });
  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: strong ? _heading : _body.copyWith(color: _receiptInk),
          ),
        ),
        Text(
          value,
          style: strong
              ? _heading.copyWith(color: _receiptCrimson)
              : _body.copyWith(color: _receiptInk),
        ),
      ],
    ),
  );
}

class _TicketMeta extends StatelessWidget {
  const _TicketMeta({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          color: _receiptMuted,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: .8,
        ),
      ),
      const SizedBox(height: 3),
      Text(
        value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: _receiptHeading,
      ),
    ],
  );
}

class _DashedRule extends StatelessWidget {
  const _DashedRule();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    child: CustomPaint(
      painter: _DashedRulePainter(),
      size: const Size(double.infinity, 1),
    ),
  );
}

class _DashedRulePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _receiptBorder
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, 0),
        Offset((x + 4).clamp(0, size.width), 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PerforationNotch extends StatelessWidget {
  const _PerforationNotch({this.right = false});
  final bool right;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 11,
    height: 22,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: _receiptPaper,
        borderRadius: BorderRadius.horizontal(
          left: right ? Radius.zero : const Radius.circular(12),
          right: right ? const Radius.circular(12) : Radius.zero,
        ),
      ),
    ),
  );
}

class _DemoBarcodePainter extends CustomPainter {
  _DemoBarcodePainter(this.value);
  final String value;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _receiptInk;
    var x = 0.0;
    final chars = value.codeUnits;
    final bits = <int>[
      1,
      0,
      1,
      1,
      0,
      1,
      0,
      for (final code in chars)
        for (var shift = 7; shift >= 0; shift--) (code >> shift) & 1,
      1,
      1,
      0,
      1,
      0,
      1,
      1,
    ];
    final unit = size.width / bits.length;
    for (final bit in bits) {
      if (bit == 1) {
        canvas.drawRect(Rect.fromLTWH(x, 0, unit * .7, size.height), paint);
      }
      x += unit;
    }
  }

  @override
  bool shouldRepaint(covariant _DemoBarcodePainter oldDelegate) =>
      oldDelegate.value != value;
}

String _displayBookingCode(String bookingId) {
  final code = bookingId.toUpperCase();
  return code.length > 24 ? code.substring(0, 24) : code;
}

class _MissingEventScreen extends StatelessWidget {
  const _MissingEventScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _receiptPaper,
    body: Center(
      child: TextButton(
        onPressed: () => context.go(RouteNames.concerts),
        child: const Text('Pesanan tidak ditemukan \u00B7 Kembali ke konser'),
      ),
    ),
  );
}

String _ticketTypeLabel(String id) =>
    id == 'regular' ? 'Reguler' : 'Jenis tiket tidak tersedia';

String _formatDate(DateTime value) {
  const months = [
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
  ];
  return '${value.day.toString().padLeft(2, '0')} ${months[value.month - 1]} ${value.year}';
}

String _formatTime(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}.${value.minute.toString().padLeft(2, '0')}';

const _heading = TextStyle(
  color: _receiptInk,
  fontSize: 20,
  fontWeight: FontWeight.w700,
);
const _eyebrow = TextStyle(
  color: _receiptCrimson,
  fontSize: 11,
  fontWeight: FontWeight.w700,
);
const _body = TextStyle(color: _receiptMuted, fontSize: 13, height: 1.5);

const _receiptPaper = Color(0xFFF7F3EB);
const _receiptSurface = Color(0xFFFFFDF9);
const _receiptInk = Color(0xFF181615);
const _receiptCrimson = Color(0xFFC42537);
const _receiptMuted = Color(0xFF675F59);
const _receiptBorder = Color(0x33231D19);
const _receiptHeading = TextStyle(
  color: _receiptInk,
  fontSize: 14,
  fontWeight: FontWeight.w700,
);
const _receiptBody = TextStyle(
  color: _receiptMuted,
  fontSize: 12,
  height: 1.45,
);
const _ticketHeading = TextStyle(
  color: _receiptInk,
  fontSize: 26,
  height: 1.12,
  fontWeight: FontWeight.w700,
);
const _bookingCodeStyle = TextStyle(
  color: _receiptInk,
  fontSize: 20,
  fontWeight: FontWeight.w700,
  letterSpacing: 1.4,
);
final _checkoutPrimaryButton = FilledButton.styleFrom(
  backgroundColor: _receiptCrimson,
  foregroundColor: _receiptPaper,
  minimumSize: const Size.fromHeight(50),
  shape: const StadiumBorder(),
  textStyle: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: .5),
);
