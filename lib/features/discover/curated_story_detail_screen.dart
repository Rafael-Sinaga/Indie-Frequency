import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/app_loading_image.dart';
import 'data/curated_story_data.dart';

class CuratedStoryDetailScreen extends StatelessWidget {
  const CuratedStoryDetailScreen({required this.storyId, super.key});

  final String storyId;

  @override
  Widget build(BuildContext context) {
    final matchingStories = curatedStories.where((item) => item.id == storyId);
    if (matchingStories.isEmpty) {
      return Scaffold(
        backgroundColor: AppColors.homeBackground,
        appBar: AppBar(title: const Text('Temuan Terkurasi')),
        body: const Center(
          child: Text(
            'Konten tidak ditemukan.',
            style: TextStyle(color: AppColors.homePrimaryText),
          ),
        ),
      );
    }
    final story = matchingStories.first;

    return Scaffold(
      key: ValueKey('curated-story-detail-${story.id}'),
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: const Text('TEMUAN TERKURASI'),
        backgroundColor: AppColors.homeBackground,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: AspectRatio(
                aspectRatio: 1.18,
                child: AppLoadingImage(
                  path: story.imagePath,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              story.eyebrow,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.homeAccent,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              story.title,
              style: GoogleFonts.oswald(
                fontSize: 32,
                height: 1.12,
                fontWeight: FontWeight.w600,
                color: AppColors.homePrimaryText,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              story.description,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 13,
                color: AppColors.homeSecondaryText,
              ),
            ),
            const SizedBox(height: 26),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(color: AppColors.primary, width: 2),
                ),
                color: AppColors.surface,
              ),
              child: Text(
                'Konten lengkap belum tersedia.',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 13,
                  color: AppColors.homeSecondaryText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
