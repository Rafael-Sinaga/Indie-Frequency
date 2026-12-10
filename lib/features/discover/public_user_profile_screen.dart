import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/auth/auth_gate.dart';
import '../../shared/widgets/catalog_empty_state.dart';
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
  State<PublicUserProfileScreen> createState() => _PublicUserProfileScreenState();
}

class _PublicUserProfileScreenState extends State<PublicUserProfileScreen> {
  late bool _followed = widget.initialFollowed;

  void _toggleFollow() {
    if (!requireAuthPrompt(context)) return;
    setState(() => _followed = !_followed);
    widget.onFollowChanged?.call(_followed);
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    final shared = <String>[...?person.match?.sharedArtists, ...?person.match?.sharedGenres];
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        backgroundColor: AppColors.homeBackground,
        foregroundColor: AppColors.homePrimaryText,
        title: Text('PROFIL PENGGUNA', style: GoogleFonts.oswald(fontSize: 18, fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).padding.bottom + 96),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: AppColors.homeSurface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.homeBorder)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                _ProfileAvatar(url: person.avatarUrl, name: person.name),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(person.name, style: GoogleFonts.oswald(fontSize: 24, height: 1.1, fontWeight: FontWeight.w700, color: AppColors.homePrimaryText)),
                  const SizedBox(height: 2),
                  Text(person.username, style: GoogleFonts.spaceGrotesk(fontSize: 13, color: AppColors.homeSecondaryText)),
                ])),
              ]),
              const SizedBox(height: 14),
              Text(person.bio?.trim().isNotEmpty == true ? person.bio! : 'Bio belum ditambahkan.', style: GoogleFonts.spaceGrotesk(fontSize: 13.5, height: 1.55, color: AppColors.homePrimaryText)),
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton.icon(
                onPressed: _toggleFollow,
                style: FilledButton.styleFrom(backgroundColor: _followed ? AppColors.homeSurface : AppColors.primary, foregroundColor: _followed ? AppColors.homePrimaryText : const Color(0xFFFFFAF6), side: _followed ? const BorderSide(color: AppColors.homeBorder) : null, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999))),
                icon: Icon(_followed ? Icons.check : Icons.add, size: 18),
                label: Text(_followed ? 'Mengikuti' : '+ Ikuti'),
              )),
            ]),
          ),
          const SizedBox(height: 20),
          if (person.match != null)
            Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: const Color(0xFFFFFDF9), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.homeBorder)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${person.score}% KECOCOKAN SELERA', style: GoogleFonts.oswald(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.crimson)),
              const SizedBox(height: 8),
              if (shared.isEmpty) const Text('Belum ada artis atau genre yang sama.') else Wrap(spacing: 8, runSpacing: 8, children: [for (final item in shared) Chip(label: Text(item))]),
            ]))
          else
            CatalogEmptyState(title: 'Belum Ada Rekomendasi Teman', subtitle: 'Kecocokan selera belum tersedia untuk profil ini.'),
          const SizedBox(height: 20),
          Text('GENRE FAVORIT', style: GoogleFonts.oswald(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.homePrimaryText)),
          const SizedBox(height: 10),
          if (person.genres.isEmpty)
            const CatalogEmptyState(title: 'Preferensi Musik Belum Tersedia')
          else
            Wrap(spacing: 8, runSpacing: 8, children: [for (final genre in person.genres) Chip(label: Text(genre))]),
        ],
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.url, required this.name});
  final String? url;
  final String name;
  @override
  Widget build(BuildContext context) {
    final initials = name.trim().isEmpty ? '♫' : name.trim().split(RegExp(r'\s+')).take(2).map((part) => part[0]).join().toUpperCase();
    return CircleAvatar(radius: 30, backgroundColor: const Color(0xFFF1EEE8), child: url?.trim().isNotEmpty == true
      ? ClipOval(child: Image.network(url!, width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (_, _, _) => Text(initials, style: const TextStyle(color: Color(0xFF55504C), fontWeight: FontWeight.w700))))
      : Text(initials, style: const TextStyle(color: Color(0xFF55504C), fontWeight: FontWeight.w700)));
  }
}
