import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/services/indie_community_service.dart';
import '../../shared/widgets/app_feedback_popup.dart';
import '../../shared/widgets/catalog_empty_state.dart';
import '../../shared/widgets/profile_avatar.dart';
import 'data/discover_people_data.dart';
import 'widgets/shared_taste_badges.dart';

class PublicUserProfileScreen extends StatefulWidget {
  const PublicUserProfileScreen({
    required this.person,
    this.initialFollowed = false,
    this.onFollowChanged,
    super.key,
  });

  final DiscoverPerson person;
  final bool initialFollowed;
  final FutureOr<void> Function(bool)? onFollowChanged;

  @override
  State<PublicUserProfileScreen> createState() =>
      _PublicUserProfileScreenState();
}

class _PublicUserProfileScreenState extends State<PublicUserProfileScreen> {
  late bool _followed = widget.initialFollowed;
  late Future<UserFollowCounts> _followCounts = _loadFollowCounts();

  Future<UserFollowCounts> _loadFollowCounts() =>
      IndieCommunityService.instance.fetchFollowCounts(widget.person.id);

  Future<void> _toggleFollow() async {
    if (!requireAuthPrompt(context)) return;
    final next = !_followed;
    setState(() {
      _followed = next;
      _followCounts = _loadFollowCounts();
    });
    final username = widget.person.username.startsWith('@')
        ? widget.person.username
        : '@${widget.person.username}';
    AppFeedbackPopup.info(
      context,
      title: next ? 'Mengikuti' : 'Berhenti Mengikuti',
      message: next
          ? 'Sekarang mengikuti $username'
          : 'Berhenti mengikuti $username',
      autoDismissAfter: const Duration(seconds: 2),
    );
    await widget.onFollowChanged?.call(next);
    if (mounted) setState(() => _followCounts = _loadFollowCounts());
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
          style: GoogleFonts.oswald(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(context).padding.bottom + 96,
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.homeSurface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.homePrimaryText.withValues(alpha: .045),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _ProfileAvatar(url: person.avatarUrl, name: person.name),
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
                const SizedBox(height: 14),
                Text(
                  person.bio?.trim().isNotEmpty == true
                      ? person.bio!
                      : 'Bio belum ditambahkan.',
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 13.5,
                    height: 1.55,
                    color: AppColors.homePrimaryText,
                  ),
                ),
                const SizedBox(height: 16),
                FutureBuilder<UserFollowCounts>(
                  future: _followCounts,
                  builder: (context, snapshot) => Row(
                    children: [
                      Text(
                        'Pengikut  ${snapshot.data?.followers ?? 0}',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 12,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Text(
                        'Mengikuti  ${snapshot.data?.following ?? 0}',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 12,
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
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
          const SizedBox(height: 20),
          if (person.match != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFDF9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.homeBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${person.score}% KECOCOKAN SELERA',
                    style: GoogleFonts.oswald(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.crimson,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (person.match?.sharedTasteBadges.isNotEmpty != true)
                    const Text('Belum ada artis atau genre yang sama.')
                  else
                    SharedTasteBadges(labels: person.match!.sharedTasteBadges),
                ],
              ),
            )
          else
            CatalogEmptyState(
              title: 'Belum Ada Rekomendasi Teman',
              subtitle: 'Kecocokan selera belum tersedia untuk profil ini.',
            ),
          const SizedBox(height: 20),
          Text(
            'GENRE FAVORIT',
            style: GoogleFonts.oswald(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.homePrimaryText,
            ),
          ),
          const SizedBox(height: 10),
          if (person.genres.isEmpty)
            const CatalogEmptyState(title: 'Preferensi Musik Belum Tersedia')
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final genre in person.genres) Chip(label: Text(genre)),
              ],
            ),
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
  Widget build(BuildContext context) =>
      ProfileAvatar(size: 60, displayName: name, avatarUrl: url);
}
