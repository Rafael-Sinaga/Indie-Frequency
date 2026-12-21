import 'package:flutter/material.dart';

class CatalogEmptyState extends StatelessWidget {
  const CatalogEmptyState({
    this.title = 'Katalog Musisi Belum Tersedia',
    this.subtitle =
        'Data musisi, band independen, dan rilisan lagu akan tampil otomatis setelah sumber API atau katalog terhubung.',
    super.key,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFDF9),
      border: Border.all(color: const Color(0x1A181615)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.graphic_eq_rounded,
          color: Color(0xFFC42537),
          size: 22,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF181615),
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF181615),
                  height: 1.45,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class CatalogLoadingState extends StatelessWidget {
  const CatalogLoadingState({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFDF9),
      border: Border.all(color: const Color(0x1A181615)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: const Row(
      children: [
        Icon(Icons.hourglass_top_rounded, color: Color(0xFFC42537), size: 22),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Memuat katalog musik…',
            style: TextStyle(
              color: Color(0xFF181615),
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

class CatalogImagePlaceholder extends StatelessWidget {
  const CatalogImagePlaceholder({this.label, super.key});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final initials = (label ?? '').trim().isEmpty
        ? '♫'
        : label!
              .trim()
              .split(RegExp(r'\s+'))
              .take(2)
              .map((part) => part[0])
              .join()
              .toUpperCase();
    return ColoredBox(
      color: const Color(0xFFF1EEE8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.album_outlined,
              color: Color(0xFF8B8580),
              size: 28,
            ),
            const SizedBox(height: 4),
            Text(
              initials,
              style: const TextStyle(
                color: Color(0xFF55504C),
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
