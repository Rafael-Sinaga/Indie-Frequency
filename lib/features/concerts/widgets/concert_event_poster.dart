import 'package:flutter/material.dart';

import '../data/concert_demo_data.dart';

/// Shows a source poster when supplied; otherwise uses event typography only.
class ConcertEventPoster extends StatelessWidget {
  const ConcertEventPoster({required this.event, this.fit = BoxFit.cover, super.key});
  final ConcertEvent event;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = event.posterUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return Image.network(
        url,
        fit: fit,
        errorBuilder: (_, _, _) => _DatePoster(event: event),
      );
    }
    return _DatePoster(event: event);
  }
}

class _DatePoster extends StatelessWidget {
  const _DatePoster({required this.event});
  final ConcertEvent event;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFF3EAE3),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.event_available_outlined, color: Color(0xFFC42537), size: 26),
          const SizedBox(height: 6),
          Text('${event.dateTime.day.toString().padLeft(2, '0')} ${_months[event.dateTime.month - 1]}',
              textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF181615), fontWeight: FontWeight.w800, fontSize: 17)),
          Text(event.dateTime.year.toString(), style: const TextStyle(color: Color(0xFF615A54), fontSize: 11)),
        ]),
      ),
    ),
  );

  static const _months = ['JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES'];
}
