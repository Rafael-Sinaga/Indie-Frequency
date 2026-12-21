import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/router_names.dart';
import '../../../app/theme/app_colors.dart';
import '../data/concert_demo_data.dart';
import '../data/demo_booking_store.dart';

class InvoiceScreen extends StatelessWidget {
  const InvoiceScreen({required this.bookingId, super.key});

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
          title: const Text('INVOICE DEMO'),
          backgroundColor: AppColors.homeBackground,
          foregroundColor: AppColors.homePrimaryText,
        ),
        body: snapshot.connectionState != ConnectionState.done
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.homeAccent),
              )
            : booking == null || event == null
            ? const Center(
                child: Text(
                  'Invoice tidak ditemukan.',
                  style: TextStyle(color: AppColors.homeSecondaryText),
                ),
              )
            : ListView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  20,
                  20,
                  MediaQuery.of(context).padding.bottom +
                      (MediaQuery.sizeOf(context).width < 680 ? 112 : 28),
                ),
                children: [
                  Text(
                    'INVOICE-${booking.id}',
                    style: const TextStyle(
                      color: AppColors.homeAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    event.title,
                    style: const TextStyle(
                      color: AppColors.homePrimaryText,
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    event.artist,
                    style: const TextStyle(color: AppColors.homeSecondaryText),
                  ),
                  const SizedBox(height: 20),
                  _InvoiceRow(
                    label: 'Tanggal invoice',
                    value: _date(booking.createdAt),
                  ),
                  _InvoiceRow(label: 'Nomor pesanan', value: booking.id),
                  _InvoiceRow(
                    label: 'Jenis tiket',
                    value: booking.ticketType == 'regular'
                        ? 'Reguler'
                        : booking.ticketType,
                  ),
                  _InvoiceRow(
                    label: 'Jumlah tiket',
                    value: '${booking.quantity}',
                  ),
                  _InvoiceRow(
                    label: 'Harga per tiket',
                    value: formatRupiah(booking.unitPrice),
                  ),
                  _InvoiceRow(
                    label: 'Subtotal',
                    value: formatRupiah(booking.subtotal),
                  ),
                  const _InvoiceRow(label: 'Biaya tambahan', value: 'Rp0'),
                  _InvoiceRow(
                    label: 'Total',
                    value: formatRupiah(booking.total),
                    emphasize: true,
                  ),
                  _InvoiceRow(
                    label: 'Metode pembayaran',
                    value: _paymentLabel(booking.paymentMethod),
                  ),
                  const _InvoiceRow(
                    label: 'Status',
                    value: 'Belum terverifikasi · demo lokal',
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
                      'Invoice ini adalah catatan lokal untuk demonstrasi. Pembayaran belum diproses atau diverifikasi dan invoice ini bukan bukti tiket masuk.',
                      style: TextStyle(
                        color: AppColors.homeSecondaryText,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () =>
                        context.go(RouteNames.ticketDetailPath(booking.id)),
                    child: const Text('KEMBALI KE RINCIAN PESANAN'),
                  ),
                ],
              ),
      );
    },
  );
}

String _paymentLabel(String method) => switch (method) {
  'qris' => 'QRIS Instan · demo lokal',
  'virtual_account' => 'Virtual Account · demo lokal',
  'ewallet' => 'E-Wallet · demo lokal',
  _ => 'Tidak tersedia',
};

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({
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

String _date(DateTime? value) {
  if (value == null) return 'Tanggal tidak tercatat';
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
