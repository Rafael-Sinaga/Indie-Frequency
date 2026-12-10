import 'package:flutter/material.dart';

import 'data/community_feed_data.dart';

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
    with SingleTickerProviderStateMixin {
  late final List<List<CommunityStory>> _groups;
  late final List<int> _storyIndices;
  late final PageController _groupController;
  late int _groupIndex;
  late AnimationController _progress;
  bool _liked = false;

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

    final safeInitialIndex = widget.initialIndex.clamp(
      0,
      widget.stories.length - 1,
    ).toInt();
    final selected = widget.stories[safeInitialIndex];
    _groupIndex = _groups.indexWhere(
      (group) => group.first.ownerId == selected.ownerId,
    );
    _storyIndices[_groupIndex] = _groups[_groupIndex].indexWhere(
      (story) => story.id == selected.id,
    );
    _groupController = PageController(initialPage: _groupIndex);
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )
      ..addListener(() {
        if (mounted) setState(() {});
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _next(_groupIndex);
      });
    _startCurrentStory();
  }

  void _startCurrentStory() {
    final story = _story;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onViewed(story.id);
    });
    _progress.forward(from: 0);
  }

  void _onGroupChanged(int index) {
    setState(() {
      _groupIndex = index;
      _liked = false;
    });
    _startCurrentStory();
  }

  void _next(int groupIndex) {
    if (!mounted || groupIndex != _groupIndex) return;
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
      Navigator.pop(context);
    }
  }

  void _previous(int groupIndex) {
    if (groupIndex != _groupIndex) return;
    if (_storyIndices[groupIndex] > 0) {
      setState(() {
        _storyIndices[groupIndex]--;
        _liked = false;
      });
      _startCurrentStory();
    } else if (groupIndex > 0) {
      _storyIndices[groupIndex - 1] = _groups[groupIndex - 1].length - 1;
      _groupController.previousPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      _startCurrentStory();
    }
  }

  @override
  void dispose() {
    _progress.dispose();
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
      itemBuilder: (context, groupIndex) => _buildGroupPage(context, groupIndex),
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
        if (groupIndex == _groupIndex) _progress.forward();
      },
      child: Stack(
        fit: StackFit.expand,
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
                      CircleAvatar(
                        backgroundColor: const Color(0xfff1eee8),
                        backgroundImage: story.avatar?.trim().isNotEmpty == true ? NetworkImage(story.avatar!) : null,
                        child: story.avatar?.trim().isNotEmpty == true
                            ? null
                            : Text(story.userName.trim().isEmpty ? '♫' : story.userName.trim().substring(0, 1).toUpperCase()),
                      ),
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
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      tooltip: 'Sukai cerita',
                      onPressed: () => setState(() => _liked = !_liked),
                      icon: Icon(
                        _liked ? Icons.favorite : Icons.favorite_border,
                        color: _liked ? Colors.redAccent : Colors.white,
                        size: 30,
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
    final fallback = ColoredBox(color: const Color(0xff342b31));
    if (story.imageBytes != null) {
      return Image.memory(
        story.imageBytes!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    if (path?.trim().isNotEmpty != true) return fallback;
    return Image.network(
      path!,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
