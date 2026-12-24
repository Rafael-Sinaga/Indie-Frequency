import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_decorations.dart';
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
      final concertTitle = event?.title ?? booking?.concertTitle ?? '';
      final artistName = event?.artist ?? booking?.artistName ?? '';
      final venue = event?.venue ?? booking?.venue ?? '';
      final eventDateTime = event?.dateTime ?? booking?.concertDateTime;
      return Scaffold(
        backgroundColor: AppColors.homeBackground,
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Kembali ke Tiket Saya',
            onPressed: () => context.go(RouteNames.myTickets),
            icon: const Icon(Icons.arrow_back),
            style:
                IconButton.styleFrom(
                  foregroundColor: AppColors.homePrimaryText,
                ).copyWith(
                  backgroundBuilder:
                      AppDecorations.secondaryIconButtonBackground,
                ),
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
            : booking == null
            ? const Center(
                child: Text(
                  'Pesanan tidak ditemukan.',
                  style: TextStyle(color: AppColors.homeSecondaryText),
                ),
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  16,
                  20,
                  MediaQuery.of(context).padding.bottom + 96,
                ),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.homeSurface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.homeBorder),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'KODE QR TIKET',
                          style: GoogleFonts.oswald(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: AppColors.homeBorder),
                          ),
                          child: QrImageView(
                            key: const ValueKey('ticket-qr-code'),
                            data: booking.qrPayload.isEmpty
                                ? '${booking.id}|${booking.concertId}|${booking.ticketType}|${booking.quantity}'
                                : booking.qrPayload,
                            version: QrVersions.auto,
                            size: 176,
                            backgroundColor: const Color(0xFFFFFFFF),
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: Color(0xFF17171D),
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Color(0xFF17171D),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          booking.id,
                          style: GoogleFonts.oswald(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            letterSpacing: .8,
                            color: AppColors.homePrimaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${concertTitle.isEmpty ? 'Konser ${booking.concertId}' : concertTitle} · ${booking.ticketType == 'regular' ? 'Reguler' : booking.ticketType}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.homeSecondaryText,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    concertTitle.isEmpty
                        ? 'Konser ${booking.concertId}'
                        : concertTitle,
                    style: GoogleFonts.oswald(
                      color: AppColors.homePrimaryText,
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    artistName,
                    style: const TextStyle(
                      color: AppColors.homeAccent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _DetailRow(label: 'Venue', value: venue),
                  _DetailRow(
                    label: 'Tanggal',
                    value: eventDateTime == null
                        ? 'Tanggal tidak tersedia'
                        : _formatDate(eventDateTime),
                  ),
                  _DetailRow(
                    label: 'Waktu',
                    value: eventDateTime == null
                        ? 'Waktu tidak tersedia'
                        : _formatTime(eventDateTime),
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
                  _DetailRow(label: 'Mode', value: booking.bookingMode),
                  _DetailRow(
                    label: 'Kursi terikat',
                    value: booking.seatCodes.join(', '),
                  ),
                  _DetailRow(
                    label: 'Lead Booker',
                    value: booking.leadBookerName,
                  ),
                  const _DetailRow(
                    label: 'QR Bundle',
                    value:
                        'Non-Splittable · tidak dapat dipisah atau dialihkan',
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
                  OutlinedButton.icon(
                    onPressed: () =>
                        context.push(RouteNames.invoicePath(booking.id)),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('LIHAT INVOICE DEMO'),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.homeSurface,
                      borderRadius: BorderRadius.circular(20),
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
  'qris' => 'QRIS Instan · demo lokal',
  'virtual_account' => 'Virtual Account · demo lokal',
  'ewallet' => 'E-Wallet · demo lokal',
  'credit' => 'Kartu kredit',
  'debit' => 'Kartu debit',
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
