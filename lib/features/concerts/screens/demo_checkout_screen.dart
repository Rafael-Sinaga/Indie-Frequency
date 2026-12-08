import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../data/concert_demo_data.dart';
import '../data/demo_booking_store.dart';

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
    final unitPrice = event.price;
    final total = count * unitPrice;
    return _CheckoutFrame(
      title: 'RINGKASAN PESANAN',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(event.title, style: _heading),
          const SizedBox(height: 6),
          Text('${event.artist} \u00B7 ${event.venue}', style: _body),
          const SizedBox(height: 4),
          Text(
            '${_formatDate(event.dateTime)} \u00B7 ${_formatTime(event.dateTime)}',
            style: _body,
          ),
          const SizedBox(height: 20),
          _SummaryRow(
            label: 'Jenis tiket',
            value: _ticketTypeLabel(ticketType),
          ),
          _SummaryRow(label: 'Jumlah', value: '$count tiket'),
          _SummaryRow(label: 'Harga per tiket', value: formatRupiah(unitPrice)),
          _SummaryRow(label: 'Subtotal', value: formatRupiah(total)),
          _SummaryRow(label: 'Biaya tambahan', value: formatRupiah(0)),
          const Divider(color: AppColors.homeBorder, height: 28),
          _SummaryRow(
            label: 'Total pembayaran',
            value: formatRupiah(total),
            strong: true,
          ),
          const Spacer(),
          const Text(
            'Total mengikuti harga pada data acara. Tidak ada biaya tambahan yang ditampilkan.',
            style: _body,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.push(
              RouteNames.demoPaymentPath(event.id, count, ticketType),
            ),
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
    setState(() => _paying = true);
    try {
      final booking = await DemoBookingStore().createLocalBooking(
        concertId: event.id,
        ticketType: widget.ticketType,
        quantity: quantity,
        unitPrice: event.price,
        paymentMethod: _paymentMethod,
      );
      if (!mounted) return;
      context.push(RouteNames.paymentResultPath(event.id, booking.id));
    } catch (_) {
      if (!mounted) return;
      setState(() => _paying = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan tidak dapat disimpan. Silakan coba lagi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final event = concertById(widget.concertId);
    if (event == null) return const _MissingEventScreen();
    final count = widget.quantity.clamp(1, 5);
    final total = event.price * count;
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
                'ewallet',
                'Dompet digital',
                Icons.account_balance_wallet_outlined,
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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.homeSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _paymentMethod == option.$1
                              ? AppColors.homeAccent
                              : AppColors.homeBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(option.$3, color: AppColors.homeAccent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              option.$2,
                              style: _body.copyWith(
                                color: AppColors.homePrimaryText,
                              ),
                            ),
                          ),
                          Icon(
                            _paymentMethod == option.$1
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: _paymentMethod == option.$1
                                ? AppColors.homeAccent
                                : AppColors.homeSecondaryText,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 18),
            _SummaryRow(
              label: 'Total pembayaran',
              value: formatRupiah(total),
              strong: true,
            ),
            const SizedBox(height: 12),
            const Text(
              'Pilihan dompet digital ini hanya demo lokal. Tidak ada transaksi finansial yang diproses; pesanan dicatat di perangkat ini dan belum berlaku sebagai tiket.',
              style: _body,
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _paying ? null : () => _pay(event, count),
              child: Text(
                _paying ? 'MENYIMPAN PESANAN...' : 'SIMPAN PESANAN DEMO',
              ),
            ),
          ],
        ),
    );
  }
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
                child: CircularProgressIndicator(color: AppColors.homeAccent),
              )
            : event == null || booking == null
            ? const _MissingEventScreen()
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    size: 56,
                    color: AppColors.homeAccent,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'PESANAN TERCATAT',
                    textAlign: TextAlign.center,
                    style: _heading,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Nomor pesanan ${booking.id}',
                    textAlign: TextAlign.center,
                    style: _body,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada verifikasi dari penyedia pembayaran. Pesanan ini belum berlaku sebagai tiket acara.',
                    textAlign: TextAlign.center,
                    style: _body,
                  ),
                  const SizedBox(height: 20),
                  _SummaryRow(
                    label: 'Total',
                    value: formatRupiah(booking.total),
                    strong: true,
                  ),
                  const SizedBox(height: 14),
                  FilledButton(
                    onPressed: () =>
                        context.push(RouteNames.invoicePath(booking.id)),
                    child: const Text('LIHAT INVOICE DEMO'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () =>
                        context.go(RouteNames.ticketDetailPath(booking.id)),
                    child: const Text('LIHAT RINCIAN PESANAN'),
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
    backgroundColor: AppColors.homeBackground,
    appBar: AppBar(
      title: Text(
        title,
        style: const TextStyle(color: AppColors.homePrimaryText, fontSize: 15),
      ),
      backgroundColor: AppColors.homeBackground,
      iconTheme: const IconThemeData(color: AppColors.homePrimaryText),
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
            style: strong
                ? _heading
                : _body.copyWith(color: AppColors.homePrimaryText),
          ),
        ),
        Text(
          value,
          style: strong
              ? _heading.copyWith(color: AppColors.homeAccent)
              : _body.copyWith(color: AppColors.homePrimaryText),
        ),
      ],
    ),
  );
}

class _MissingEventScreen extends StatelessWidget {
  const _MissingEventScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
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
  color: AppColors.homePrimaryText,
  fontSize: 20,
  fontWeight: FontWeight.w700,
);
const _eyebrow = TextStyle(
  color: AppColors.homeAccent,
  fontSize: 11,
  fontWeight: FontWeight.w700,
);
const _body = TextStyle(
  color: AppColors.homeSecondaryText,
  fontSize: 13,
  height: 1.5,
);
