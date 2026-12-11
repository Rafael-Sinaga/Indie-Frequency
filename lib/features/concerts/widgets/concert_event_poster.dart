import 'package:flutter/material.dart';

import '../data/concert_demo_data.dart';

/// Image-only concert card background with a text-free editorial fallback.
class ConcertEventPoster extends StatelessWidget {
  const ConcertEventPoster({required this.event, this.fit = BoxFit.cover, super.key});

  final ConcertEvent event;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = event.posterUrl?.trim();
    if (url == null || url.isEmpty) return const _AbstractConcertArtwork();
    return Image.network(
      url,
      fit: fit,
      loadingBuilder: (context, child, progress) => progress == null
          ? child
          : const _AbstractConcertArtwork(),
      errorBuilder: (_, _, _) => const _AbstractConcertArtwork(),
    );
  }
}

class _AbstractConcertArtwork extends StatelessWidget {
  const _AbstractConcertArtwork();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: Color(0xFF21191A),
    child: Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF181615), Color(0xFF54232B), Color(0xFF181615)],
            ),
          ),
        ),
        Positioned(
          left: -46,
          top: -60,
          child: _EditorialShape(
            width: 142,
            height: 250,
            color: Color(0xFFC42537),
            radius: 90,
            angle: -.28,
          ),
        ),
        Positioned(
          right: -42,
          top: 10,
          child: _VinylGrooves(size: 208),
        ),
        Positioned(
          left: 18,
          bottom: -76,
          child: _EditorialShape(
            width: 200,
            height: 142,
            color: Color(0x66F3B7BE),
            radius: 80,
            angle: .14,
          ),
        ),
        Positioned(
          right: 40,
          bottom: 38,
          child: _VinylGrooves(size: 78, subtle: true),
        ),
      ],
    ),
  );
}

class _EditorialShape extends StatelessWidget {
  const _EditorialShape({
    required this.width,
    required this.height,
    required this.color,
    required this.radius,
    required this.angle,
  });

  final double width;
  final double height;
  final Color color;
  final double radius;
  final double angle;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: angle,
    child: Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

class _VinylGrooves extends StatelessWidget {
  const _VinylGrooves({required this.size, this.subtle = false});

  final double size;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final lineColor = subtle ? const Color(0x55FFFDF9) : const Color(0x88FFFDF9);
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x22181615),
          border: Border.all(color: lineColor, width: 1.2),
        ),
        child: Padding(
          padding: EdgeInsets.all(size * .13),
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: lineColor, width: 1),
            ),
            child: Padding(
              padding: EdgeInsets.all(size * .17),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0x66C42537),
                  border: Border.all(color: lineColor, width: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
