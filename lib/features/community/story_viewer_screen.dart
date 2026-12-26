import 'package:flutter/material.dart';

import '../../core/services/indie_story_service.dart';
import '../../shared/widgets/profile_avatar.dart';
import 'data/community_feed_data.dart';

Future<bool?> openStoryViewer(
  BuildContext context, {
  required List<CommunityStory> stories,
  required int initialIndex,
  required ValueChanged<String> onViewed,
}) => Navigator.of(context, rootNavigator: true).push<bool>(
  MaterialPageRoute<bool>(
    builder: (_) => StoryViewerScreen(
      stories: stories,
      initialIndex: initialIndex,
      onViewed: onViewed,
    ),
  ),
);

class StoryViewerScreen extends StatefulWidget {
  const StoryViewerScreen({
    super.key,
    required this.stories,
    required this.initialIndex,
    required this.onViewed,
  });

  final List<CommunityStory> stories;
  final int initialIndex;
  final ValueChanged<String> onViewed;

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with TickerProviderStateMixin {
  late final List<List<CommunityStory>> _groups;
  late final List<int> _storyIndices;
  late final PageController _groupController;
  late int _groupIndex;
  late AnimationController _progress;
  late final AnimationController _likeBounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  late final Animation<double> _likeScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.22,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 42,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.22,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 58,
    ),
  ]).animate(_likeBounce);
  bool _liked = false;
  bool _isAdvancing = false;

  CommunityStory get _story => _groups[_groupIndex][_storyIndices[_groupIndex]];

  @override
  void initState() {
    super.initState();
    final grouped = <String, List<CommunityStory>>{};
    for (final story in widget.stories) {
      grouped.putIfAbsent(story.ownerId, () => []).add(story);
    }
    _groups = grouped.values.toList();
    _storyIndices = List<int>.filled(_groups.length, 0);

    final safeInitialIndex = widget.initialIndex
        .clamp(0, widget.stories.length - 1)
        .toInt();
    final selected = widget.stories[safeInitialIndex];
    _groupIndex = _groups.indexWhere(
      (group) => group.first.ownerId == selected.ownerId,
    );
    _storyIndices[_groupIndex] = _groups[_groupIndex].indexWhere(
      (story) => story.id == selected.id,
    );
    _groupController = PageController(initialPage: _groupIndex);
    _progress =
        AnimationController(vsync: this, duration: const Duration(seconds: 5))
          ..addListener(() {
            if (mounted) setState(() {});
          })
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _next(_groupIndex);
          });
    _startCurrentStory();
  }

  void _startCurrentStory() {
    _isAdvancing = false;
    _likeBounce.stop();
    _likeBounce.value = 0;
    final story = _story;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onViewed(story.id);
    });
    _progress.forward(from: 0);
  }

  void _onGroupChanged(int index) {
    _progress.stop();
    setState(() {
      _groupIndex = index;
      _liked = false;
      _isAdvancing = false;
    });
    _startCurrentStory();
  }

  void _next(int groupIndex) {
    if (!mounted || groupIndex != _groupIndex || _isAdvancing) return;
    _isAdvancing = true;
    _progress.stop();
    if (_storyIndices[groupIndex] + 1 < _groups[groupIndex].length) {
      setState(() {
        _storyIndices[groupIndex]++;
        _liked = false;
      });
      _startCurrentStory();
    } else if (groupIndex + 1 < _groups.length) {
      _groupController.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  void _previous(int groupIndex) {
    if (!mounted || groupIndex != _groupIndex || _isAdvancing) return;
    _progress.stop();
    if (_storyIndices[groupIndex] > 0) {
      _isAdvancing = true;
      setState(() {
        _storyIndices[groupIndex]--;
        _liked = false;
      });
      _startCurrentStory();
    } else if (groupIndex > 0) {
      _isAdvancing = true;
      _storyIndices[groupIndex - 1] = _groups[groupIndex - 1].length - 1;
      _groupController.previousPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      _startCurrentStory();
    }
  }

  Future<void> _showViewers(CommunityStory story) async {
    final viewers = await IndieStoryService.instance.fetchViewers(story);
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PENONTON CERITA Â· ${viewers.length}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              if (viewers.isEmpty) const Text('Belum ada penonton.'),
              for (final viewer in viewers)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundImage: viewer.avatarUrl == null
                        ? null
                        : NetworkImage(viewer.avatarUrl!),
                    child: viewer.avatarUrl == null
                        ? Text(
                            viewer.viewerName.isEmpty
                                ? 'P'
                                : viewer.viewerName
                                      .substring(0, 1)
                                      .toUpperCase(),
                          )
                        : null,
                  ),
                  title: Text(viewer.viewerName),
                  trailing: Text(
                    '${viewer.viewedAt.hour.toString().padLeft(2, '0')}:${viewer.viewedAt.minute.toString().padLeft(2, '0')}',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _progress.dispose();
    _likeBounce.dispose();
    _groupController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: PageView.builder(
      controller: _groupController,
      itemCount: _groups.length,
      onPageChanged: _onGroupChanged,
      itemBuilder: (context, groupIndex) =>
          _buildGroupPage(context, groupIndex),
    ),
  );

  Widget _buildGroupPage(BuildContext context, int groupIndex) {
    final stories = _groups[groupIndex];
    final story = stories[_storyIndices[groupIndex]];
    return GestureDetector(
      onTapUp: (details) {
        if (details.localPosition.dx < MediaQuery.sizeOf(context).width / 2) {
          _previous(groupIndex);
        } else {
          _next(groupIndex);
        }
      },
      onLongPressStart: (_) {
        if (groupIndex == _groupIndex) _progress.stop();
      },
      onLongPressEnd: (_) {
        if (groupIndex == _groupIndex && mounted) _progress.forward();
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          _storyImage(story),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xb8000000),
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xd1000000),
                ],
                stops: [0, .22, .62, 1],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var index = 0; index < stories.length; index++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: index < _storyIndices[groupIndex]
                                    ? 1
                                    : index == _storyIndices[groupIndex] &&
                                          groupIndex == _groupIndex
                                    ? _progress.value
                                    : 0,
                                minHeight: 3,
                                backgroundColor: Colors.white38,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ProfileAvatar(
                        size: 40,
                        displayName: story.userName,
                        avatarUrl: story.avatar,
                      ),
                      /* CircleAvatar(
                        backgroundColor: const Color(0xfff1eee8),
                        backgroundImage: story.avatar?.trim().isNotEmpty == true
                            ? NetworkImage(story.avatar!)
                            : null,
                        child: story.avatar?.trim().isNotEmpty == true
                            ? null
                            : Text(
                                story.userName.trim().isEmpty
                                    ? 'â™«'
                                    : story.userName
                                          .trim()
                                          .substring(0, 1)
                                          .toUpperCase(),
                              ),
                      ), */
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              story.userName,
                              style: const TextStyle(
                                color: Color(0xfffffaf6),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              story.timestamp,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Tutup cerita',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    story.trackTitle,
                    style: const TextStyle(
                      color: Color(0xfffffaf6),
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    story.artistName,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    story.caption,
                    style: const TextStyle(color: Colors.white, fontSize: 15),
                  ),
                  if (story.isOwnStory)
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        tooltip: 'Hapus cerita',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.white,
                        ),
                        onPressed: () async {
                          _progress.stop();
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (dialogContext) => AlertDialog(
                              title: const Text('Hapus Cerita?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, false),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      Navigator.pop(dialogContext, true),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
                          );
                          if (!mounted) return;
                          if (confirmed != true) {
                            _progress.forward();
                            return;
                          }
                          try {
                            final deleted = await IndieStoryService.instance
                                .deleteStory(story.id);
                            if (!deleted)
                              throw StateError(
                                'RLS/permission denied or story not found.',
                              );
                            if (mounted) {
                              Navigator.of(context).pop(true);
                            }
                          } catch (error) {
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.toString())),
                            );
                            _progress.forward();
                          }
                        },
                      ),
                    ),
                  if (story.isOwnStory)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: ValueKey('story-viewers-${story.id}'),
                        onPressed: () => _showViewers(story),
                        icon: const Icon(
                          Icons.visibility_outlined,
                          color: Colors.white,
                        ),
                        label: Text(
                          'Dilihat oleh ${story.viewCount} orang',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: 'Sukai cerita',
                      onPressed: () {
                        setState(() => _liked = !_liked);
                        if (!MediaQuery.disableAnimationsOf(context)) {
                          _likeBounce.forward(from: 0);
                        }
                      },
                      icon: ScaleTransition(
                        scale: _likeScale,
                        child: AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 180),
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: ScaleTransition(
                                  scale: animation,
                                  child: child,
                                ),
                              ),
                          child: Icon(
                            _liked ? Icons.favorite : Icons.favorite_border,
                            key: ValueKey(_liked),
                            color: _liked ? Colors.redAccent : Colors.white,
                            size: 30,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _storyImage(CommunityStory story) {
    final path = story.imageUrl;
    final artwork =
        story.trackAttachment?['artworkUrl']?.toString() ??
        story.trackAttachment?['coverUrl']?.toString();
    final fallback = artwork?.trim().isNotEmpty == true
        ? Image.network(
            artwork!,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) =>
                const ColoredBox(color: Color(0xff342b31)),
          )
        : const ColoredBox(color: Color(0xff342b31));
    if (story.imageBytes != null) {
      return Image.memory(
        story.imageBytes!,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    if (path?.trim().isNotEmpty != true) return fallback;
    return Image.network(
      path!,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
