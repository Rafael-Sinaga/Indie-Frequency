import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../data/community_feed_data.dart';

class CommunityStoriesBar extends StatelessWidget {
  const CommunityStoriesBar({
    super.key,
    required this.stories,
    required this.currentUserId,
    required this.onAdd,
    required this.onOpen,
    this.currentUserName = 'Cerita Anda',
    this.currentUserAvatar,
    this.currentUserAvatarBytes,
    this.scrollKey = const ValueKey('community-circle-scroll'),
  });

  final List<CommunityStory> stories;
  final String currentUserId;
  final String currentUserName;
  final String? currentUserAvatar;
  final Uint8List? currentUserAvatarBytes;
  final VoidCallback onAdd;
  final ValueChanged<CommunityStory> onOpen;
  final Key scrollKey;

  @override
  Widget build(BuildContext context) {
    final own = stories
        .where((story) => story.ownerId == currentUserId)
        .toList();
    final ownStory = own.isEmpty ? null : own.first;
    final others = stories
        .where((story) => story.ownerId != currentUserId)
        .toList();
    return SizedBox(
      height: 68,
      child: ListView(
        key: scrollKey,
        scrollDirection: Axis.horizontal,
        children: [
          _StoryItem(
            label: ownStory?.userName ?? currentUserName,
            avatar: ownStory?.avatar ?? currentUserAvatar,
            avatarBytes: ownStory == null ? currentUserAvatarBytes : null,
            viewed: ownStory?.isViewed ?? false,
            showRing: ownStory != null,
            showAdd: true,
            onTap: ownStory == null ? onAdd : () => onOpen(ownStory),
          ),
          for (final story in others)
            _StoryItem(
              label: story.userName,
              avatar: story.avatar,
              viewed: story.isViewed,
              showRing: true,
              onTap: () => onOpen(story),
            ),
        ],
      ),
    );
  }
}

class _StoryItem extends StatelessWidget {
  const _StoryItem({
    required this.label,
    required this.avatar,
    required this.viewed,
    required this.onTap,
    this.showAdd = false,
    this.showRing = false,
    this.avatarBytes,
  });
  final String label;
  final String? avatar;
  final bool viewed;
  final bool showAdd;
  final bool showRing;
  final Uint8List? avatarBytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 68,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: showRing
                      ? Border.all(
                          color: viewed
                              ? AppColors.homeBorder
                              : AppColors.homeAccent,
                          width: 2,
                        )
                      : null,
                ),
                child: ClipOval(
                  child: SizedBox.square(
                    dimension: 38,
                    child: avatarBytes?.isNotEmpty == true
                        ? Image.memory(
                            avatarBytes!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _networkAvatar(),
                          )
                        : _networkAvatar(),
                  ),
                ),
              ),
              if (showAdd)
                Positioned(
                  right: -1,
                  bottom: -1,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: AppColors.homeAccent,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.homeBackground,
                        width: 2,
                      ),
                    ),
                    child: const Icon(Icons.add, size: 12, color: Colors.white),
                  ),
                ),
            ],
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.homeSecondaryText,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _networkAvatar() => avatar?.trim().isNotEmpty == true
      ? Image.network(
          avatar!,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _fallback(),
        )
      : _fallback();

  Widget _fallback() => ColoredBox(
    color: AppColors.homeSurface,
    child: Center(
      child: Icon(
        Icons.person_outline_rounded,
        color: AppColors.homeSecondaryText,
        size: 22,
      ),
    ),
  );
}
