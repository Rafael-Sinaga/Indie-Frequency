import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import 'data/discover_people_data.dart';

class PublicUserProfileScreen extends StatefulWidget {
  const PublicUserProfileScreen({
    required this.person,
    this.initialFollowed = false,
    this.onFollowChanged,
    super.key,
  });

  final DiscoverPerson person;
  final bool initialFollowed;
  final ValueChanged<bool>? onFollowChanged;

  @override
  State<PublicUserProfileScreen> createState() =>
      _PublicUserProfileScreenState();
}

class _PublicUserProfileScreenState extends State<PublicUserProfileScreen> {
  late bool _followed = widget.initialFollowed;

  String get _bio {
    if (widget.person.genres.contains('Psych Rock')) {
      return 'Pengumpul rilisan psych rock, sesi larut malam, dan catatan panggung independen. Profil publik contoh untuk penjelajahan komunitas.';
    }
    return 'Pendengar dream pop dan folk alternatif yang gemar mengarsipkan rilisan independen. Profil publik contoh untuk penjelajahan komunitas.';
  }

  List<({String title, String subtitle})> get _collections => [
    (
      title: '${widget.person.genres.first} Larut Malam',
      subtitle: '14 lagu · Kurasi pendengar',
    ),
    (
      title: 'Catatan Skena Lokal',
      subtitle: '9 lagu · Koleksi contoh',
    ),
  ];

  void _toggleFollow() {
    setState(() => _followed = !_followed);
    widget.onFollowChanged?.call(_followed);
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        backgroundColor: AppColors.homeBackground,
        foregroundColor: AppColors.homePrimaryText,
        title: Text(
          'PROFIL PENGGUNA',
          style: GoogleFonts.oswald(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.homePrimaryText,
          ),
        ),
      ),
      body: ListView(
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
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.homeBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: person.avatarColor,
                      child: Text(
                        person.initials,
                        style: GoogleFonts.oswald(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink950,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            person.name,
                            style: GoogleFonts.oswald(
                              fontSize: 24,
                              height: 1.1,
                              fontWeight: FontWeight.w700,
                              color: AppColors.homePrimaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            person.username,
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 13,
                              color: AppColors.homeSecondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  _bio,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppColors.homePrimaryText,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _toggleFollow,
                    style: FilledButton.styleFrom(
                      backgroundColor: _followed
                          ? AppColors.homeSurface
                          : AppColors.primary,
                      foregroundColor: _followed
                          ? AppColors.homePrimaryText
                          : const Color(0xFFFFFAF6),
                      side: _followed
                          ? const BorderSide(color: AppColors.homeBorder)
                          : null,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: Icon(_followed ? Icons.check : Icons.add, size: 18),
                    label: Text(_followed ? 'Mengikuti' : '+ Ikuti'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'ARTIS & GENRE YANG SAMA',
            style: GoogleFonts.oswald(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.homePrimaryText,
            ),
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  person.reasonArtist,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.homePrimaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  person.reasonGenre,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 12.5,
                    color: AppColors.homeSecondaryText,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final genre in person.genres)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.subtle,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          genre,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          const SizedBox(height: 24),
          Text(
            'KOLEKSI MUSIK',
            style: GoogleFonts.oswald(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.homePrimaryText,
            ),
          ),
          const SizedBox(height: 10),
          for (final collection in _collections) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.homeSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.homeBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.subtle,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.library_music_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          collection.title,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.homePrimaryText,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          collection.subtitle,
                          style: GoogleFonts.spaceGrotesk(
                            fontSize: 12,
                            color: AppColors.homeSecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}
