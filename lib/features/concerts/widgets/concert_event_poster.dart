import 'package:flutter/material.dart';

import '../data/concert_demo_data.dart';

/// Uses live event artwork when available and always keeps a designed fallback.
class ConcertEventPoster extends StatelessWidget {
  const ConcertEventPoster({required this.event, this.fit = BoxFit.cover, super.key});
  final ConcertEvent event;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = event.posterUrl?.trim().isNotEmpty == true
        ? event.posterUrl!.trim()
        : event.artistImageUrl?.trim().isNotEmpty == true
        ? event.artistImageUrl!.trim()
        : null;
    if (url == null) return _EditorialPoster(event: event);
    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : _EditorialPoster(event: event),
      errorBuilder: (_, _, _) => _EditorialPoster(event: event),
    );
  }
}

class _EditorialPoster extends StatelessWidget {
  const _EditorialPoster({required this.event});
  final ConcertEvent event;

  @override
  Widget build(BuildContext context) {
    final month = _months[event.dateTime.month - 1];
    return ColoredBox(
      color: const Color(0xFF21191A),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -42,
            right: -36,
            child: Transform.rotate(
              angle: -.24,
              child: Container(
                width: 118,
                height: 210,
                decoration: const BoxDecoration(
                  color: Color(0xFFC42537),
                  borderRadius: BorderRadius.all(Radius.circular(60)),
                ),
              ),
            ),
          ),
          Positioned(
            right: 23,
            top: 42,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x66FFFDF9), width: 1.2),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  month,
                  style: const TextStyle(
                    color: Color(0xFFFFFDF9),
                    fontSize: 11,
                    letterSpacing: 1.2,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  event.dateTime.day.toString().padLeft(2, '0'),
                  style: const TextStyle(
                    color: Color(0xFFFFFDF9),
                    fontSize: 42,
                    height: 1.02,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  event.dateTime.year.toString(),
                  style: const TextStyle(color: Color(0xFFE8DCD8), fontSize: 11),
                ),
                const Spacer(),
                Text(
                  event.artist.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFF3B7BE),
                    fontSize: 9,
                    letterSpacing: .7,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  event.title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFFFFDF9),
                    fontSize: 17,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 9),
                _PosterPill(icon: Icons.location_on_outlined, label: event.location),
                const SizedBox(height: 4),
                _PosterPill(icon: Icons.place_outlined, label: event.venue),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static const _months = [
    'JANUARI', 'FEBRUARI', 'MARET', 'APRIL', 'MEI', 'JUNI',
    'JULI', 'AGUSTUS', 'SEPTEMBER', 'OKTOBER', 'NOVEMBER', 'DESEMBER',
  ];
}

class _PosterPill extends StatelessWidget {
  const _PosterPill({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 12, color: const Color(0xFFF3B7BE)),
      const SizedBox(width: 4),
      Expanded(
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Color(0xFFFFFDF9), fontSize: 9),
        ),
      ),
    ],
  );
}
