import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../data/concert_demo_data.dart';
import '../data/demo_booking_store.dart';

class TicketDetailScreen extends StatelessWidget {
  const TicketDetailScreen({required this.bookingId, super.key});
  final String bookingId;

  @override
  Widget build(BuildContext context) => FutureBuilder<ConcertBooking?>(
    future: DemoBookingStore().getBooking(bookingId),
    builder: (context, snapshot) {
      final booking = snapshot.data;
      final event = booking == null ? null : concertById(booking.concertId);
      return Scaffold(
        backgroundColor: AppColors.homeBackground,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali ke Tiket Saya',
            onPressed: () => context.go(RouteNames.myTickets),
            icon: const Icon(Icons.arrow_back),
          ),
          title: const Text(
            'RINCIAN PESANAN',
            style: TextStyle(color: AppColors.homePrimaryText, fontSize: 15),
          ),
          backgroundColor: AppColors.homeBackground,
          iconTheme: const IconThemeData(color: AppColors.homePrimaryText),
        ),
        body: snapshot.connectionState != ConnectionState.done
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.homeAccent),
              )
            : booking == null || event == null
            ? const Center(
                child: Text(
                  'Pesanan tidak ditemukan.',
                  style: TextStyle(color: AppColors.homeSecondaryText),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(
                      color: AppColors.homePrimaryText,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    event.artist,
                    style: const TextStyle(color: AppColors.homeAccent),
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(label: 'Venue', value: event.venue),
                  _DetailRow(
                    label: 'Tanggal',
                    value: _formatDate(event.dateTime),
                  ),
                  _DetailRow(
                    label: 'Waktu',
                    value: _formatTime(event.dateTime),
                  ),
                  _DetailRow(
                    label: 'Jenis tiket',
                    value: booking.ticketType == 'regular'
                        ? 'Reguler'
                        : booking.ticketType,
                  ),
                  _DetailRow(
                    label: 'Jumlah',
                    value: '${booking.quantity} tiket',
                  ),
                  _DetailRow(
                    label: 'Harga per tiket',
                    value: formatRupiah(booking.unitPrice),
                  ),
                  _DetailRow(
                    label: 'Subtotal',
                    value: formatRupiah(booking.subtotal),
                  ),
                  const _DetailRow(label: 'Biaya tambahan', value: 'Rp0'),
                  _DetailRow(
                    label: 'Total',
                    value: formatRupiah(booking.total),
                    emphasize: true,
                  ),
                  _DetailRow(
                    label: 'Metode pembayaran',
                    value: _paymentLabel(booking.paymentMethod),
                  ),
                  _DetailRow(label: 'Nomor pesanan', value: booking.id),
                  const _DetailRow(
                    label: 'Status',
                    value: 'Belum terverifikasi',
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.homeSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.homeBorder),
                    ),
                    child: const Text(
                      'Pesanan tersimpan lokal. Pembayaran belum diverifikasi dan rincian ini belum berlaku sebagai tiket masuk.',
                      style: TextStyle(
                        color: AppColors.homeSecondaryText,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });
  final String label;
  final String value;
  final bool emphasize;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.homeSecondaryText),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              color: emphasize
                  ? AppColors.homeAccent
                  : AppColors.homePrimaryText,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    ),
  );
}

String _paymentLabel(String method) => switch (method) {
  'credit' => 'Kartu kredit',
  'debit' => 'Kartu debit',
  'ewallet' => 'Dompet digital',
  _ => 'Tidak dipilih',
};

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
