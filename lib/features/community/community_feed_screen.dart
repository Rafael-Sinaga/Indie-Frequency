import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_radii.dart';
import '../../app/theme/app_spacing.dart';
import '../../shared/widgets/app_components.dart';
import 'data/community_feed_data.dart';

enum _FeedTab { forYou, following }

class CommunityFeedScreen extends StatefulWidget {
  const CommunityFeedScreen({super.key});

  @override
  State<CommunityFeedScreen> createState() => _CommunityFeedScreenState();
}

class _CommunityFeedScreenState extends State<CommunityFeedScreen> {
  _FeedTab _tab = _FeedTab.forYou;
  final Set<String> _liked = {};
  final Map<String, List<String>> _sessionComments = {};
  String _query = '';

  List<CommunityPost> get _visiblePosts => communityPosts.where((post) {
    final matchesTab = _tab == _FeedTab.forYou || post.isFollowed;
    final normalizedQuery = _query.trim().toLowerCase();
    final matchesQuery =
        normalizedQuery.isEmpty ||
        post.author.toLowerCase().contains(normalizedQuery) ||
        post.caption.toLowerCase().contains(normalizedQuery) ||
        post.category.toLowerCase().contains(normalizedQuery);
    return matchesTab && matchesQuery;
  }).toList();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: ListView(
              key: const ValueKey('community-feed-scroll'),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                _buildCircle(),
                const SizedBox(height: AppSpacing.xl),
                _buildTabs(),
                const SizedBox(height: AppSpacing.md),
                _buildComposer(),
                const SizedBox(height: AppSpacing.md),
                if (_visiblePosts.isEmpty)
                  _buildEmptyState()
                else
                  for (final post in _visiblePosts) ...[
                    _CommunityPostCard(
                      key: ValueKey('community-post-${post.id}'),
                      post: post,
                      liked: _liked.contains(post.id),
                      commentCount:
                          post.comments +
                          (_sessionComments[post.id]?.length ?? 0),
                      onLike: () => setState(() {
                        if (!_liked.add(post.id)) _liked.remove(post.id);
                      }),
                      onComment: () => _showComments(post),
                      onShare: () => _share(post),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildHeader() => SizedBox(
    height: 144,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                'INDIE FREQUENCY',
                style: _text(
                  10,
                  AppColors.homeSecondaryText,
                  weight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              IconButton(
                key: const ValueKey('community-search'),
                tooltip: 'Cari komunitas',
                onPressed: _search,
                icon: SvgPicture.asset(
                  'assets/icons/search.svg',
                  width: 20,
                  height: 20,
                  colorFilter: const ColorFilter.mode(
                    AppColors.homePrimaryText,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              IconButton(
                key: const ValueKey('community-notifications'),
                tooltip: 'Notifikasi',
                onPressed: _showNotifications,
                icon: SvgPicture.asset(
                  'assets/icons/bell.svg',
                  width: 20,
                  height: 20,
                  colorFilter: const ColorFilter.mode(
                    AppColors.homePrimaryText,
                    BlendMode.srcIn,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Komunitas',
                    style: _editorial(32, AppColors.homePrimaryText),
                  ),
                ],
              ),
              Text(
                'Beda selera. Satu frekuensi.',
                style: _text(13, AppColors.homeSecondaryText),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _buildCircle() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text('LINGKARANMU', style: _editorial(18, AppColors.homePrimaryText)),
          const Spacer(),
          Text(
            'TEMAN MUSIK',
            style: _text(
              10,
              AppColors.homeSecondaryText,
              weight: FontWeight.w700,
              letterSpacing: .8,
            ),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      SizedBox(
        height: 66,
        child: ListView(
          key: const ValueKey('community-circle-scroll'),
          scrollDirection: Axis.horizontal,
          children: [
            _CircleItem(
              label: 'Bagikan',
              create: true,
              onTap: _showComposerInfo,
            ),
            for (final member in communityMembers)
              _CircleItem(
                label: member.name,
                avatar: member.avatarAsset,
                onTap: () => _showMemberInfo(member),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _buildTabs() => Row(
    children: [
      Expanded(
        child: _FeedTabButton(
          key: const ValueKey('community-tab-for-you'),
          label: 'Untukmu',
          selected: _tab == _FeedTab.forYou,
          onTap: () => setState(() => _tab = _FeedTab.forYou),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: _FeedTabButton(
          key: const ValueKey('community-tab-following'),
          label: 'Mengikuti',
          selected: _tab == _FeedTab.following,
          onTap: () => setState(() => _tab = _FeedTab.following),
        ),
      ),
    ],
  );

  Widget _buildComposer() => AppSurfaceCard(
    padding: EdgeInsets.zero,
    child: InkWell(
      key: const ValueKey('community-composer'),
      borderRadius: BorderRadius.circular(AppRadii.large),
      onTap: _showComposerInfo,
      child: SizedBox(
        height: 84,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              const AppAvatar(
                assetPath: 'assets/images/profile-avatar.png',
                size: 40,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Lagi dengerin apa?',
                      style: _text(
                        14,
                        AppColors.homePrimaryText,
                        weight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Temuan baru? Bagikan di sini.',
                      style: _text(12, AppColors.homeSecondaryText),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.add_circle_outline,
                color: AppColors.homeAccent,
                size: 26,
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _buildEmptyState() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
    child: Column(
      children: [
        const Icon(Icons.forum_outlined, color: AppColors.homeAccent, size: 32),
        const SizedBox(height: AppSpacing.md),
        Text(
          _query.isNotEmpty
              ? 'Tidak ada post yang cocok.'
              : 'Belum ada post dari lingkaranmu.',
          textAlign: TextAlign.center,
          style: _text(14, AppColors.homePrimaryText, weight: FontWeight.w600),
        ),
      ],
    ),
  );

  Future<void> _search() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) => _CommunitySearchDialog(initialQuery: _query),
    );
    if (value != null && mounted) setState(() => _query = value);
  }

  void _showNotifications() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.homeSurface,
      icon: const Icon(Icons.notifications_none, color: AppColors.homeAccent),
      title: Text(
        'NOTIFIKASI',
        style: _editorial(20, AppColors.homePrimaryText),
      ),
      content: Text(
        'Notifikasi komunitas belum tersedia di versi lokal ini.',
        style: _text(13, AppColors.homeSecondaryText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('TUTUP'),
        ),
      ],
    ),
  );

  void _showComposerInfo() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.homeSurface,
      title: Text(
        'Bagikan temuan musik',
        style: _editorial(20, AppColors.homePrimaryText),
      ),
      content: Text(
        'Pembuatan post belum tersedia. Belum ada yang dipublikasikan.',
        style: _text(13, AppColors.homeSecondaryText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('MENGERTI'),
        ),
      ],
    ),
  );

  void _showMemberInfo(CommunityMember member) => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.homeSurface,
      title: Text(
        member.name,
        style: _editorial(20, AppColors.homePrimaryText),
      ),
      content: Text(
        'Profil komunitas belum tersedia. Post yang dibagikan tetap bisa kamu jelajahi di feed.',
        style: _text(13, AppColors.homeSecondaryText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('TUTUP'),
        ),
      ],
    ),
  );

  void _showComments(CommunityPost post) => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.homeSurface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: _CommunityCommentsSheet(
          caption: post.caption,
          comments: _sessionComments[post.id] ?? const [],
          onSubmit: (comment) => setState(() {
            (_sessionComments[post.id] ??= []).add(comment);
          }),
        ),
      ),
    ),
  );

  Future<void> _share(CommunityPost post) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.homeSurface,
        title: Text(
          'BAGIKAN CAPTION',
          style: _editorial(20, AppColors.homePrimaryText),
        ),
        content: SelectableText(
          post.caption,
          style: _text(13, AppColors.homePrimaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('TUTUP'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await Clipboard.setData(ClipboardData(text: post.caption));
                if (!mounted || !dialogContext.mounted) return;
                Navigator.pop(dialogContext);
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.homeSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      content: const Text('Caption disalin untuk dibagikan.'),
                    ),
                  );
              } catch (_) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Caption tidak dapat disalin pada perangkat ini.',
                      ),
                    ),
                  );
                }
              }
            },
            child: const Text('SALIN TEKS'),
          ),
        ],
      ),
    );
  }
}

class _CommunityCommentsSheet extends StatefulWidget {
  const _CommunityCommentsSheet({
    required this.caption,
    required this.comments,
    required this.onSubmit,
  });
  final String caption;
  final List<String> comments;
  final ValueChanged<String> onSubmit;

  @override
  State<_CommunityCommentsSheet> createState() =>
      _CommunityCommentsSheetState();
}

class _CommunityCommentsSheetState extends State<_CommunityCommentsSheet> {
  late final _controller = TextEditingController();
  late final List<String> _comments = List.of(widget.comments);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    widget.onSubmit(value);
    setState(() => _comments.add(value));
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DISKUSI', style: _editorial(20, AppColors.homePrimaryText)),
        const SizedBox(height: 8),
        Text(widget.caption, style: _text(13, AppColors.homeSecondaryText)),
        const SizedBox(height: 10),
        if (_comments.isEmpty)
          Text(
            'Belum ada balasan di sesi ini.',
            style: _text(12, AppColors.homeSecondaryText),
          )
        else
          for (final comment in _comments)
            Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Text(comment, style: _text(13, AppColors.homePrimaryText)),
            ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                key: const ValueKey('community-comment-field'),
                controller: _controller,
                maxLength: 240,
                decoration: const InputDecoration(
                  hintText: 'Tulis balasan di sesi ini',
                ),
              ),
            ),
            IconButton(
              key: const ValueKey('community-comment-send'),
              tooltip: 'Kirim balasan',
              onPressed: _submit,
              icon: const Icon(Icons.send_rounded, color: AppColors.homeAccent),
            ),
          ],
        ),
        Text(
          'Balasan hanya tersimpan selama layar ini terbuka.',
          style: _text(10, AppColors.homeSecondaryText),
        ),
      ],
    ),
  );
}

class _CommunitySearchDialog extends StatefulWidget {
  const _CommunitySearchDialog({required this.initialQuery});
  final String initialQuery;

  @override
  State<_CommunitySearchDialog> createState() => _CommunitySearchDialogState();
}

class _CommunitySearchDialogState extends State<_CommunitySearchDialog> {
  late final _controller = TextEditingController(text: widget.initialQuery);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.homeSurface,
    title: Text(
      'Cari komunitas',
      style: _editorial(21, AppColors.homePrimaryText),
    ),
    content: TextField(
      key: const ValueKey('community-search-field'),
      controller: _controller,
      autofocus: true,
      style: _text(14, AppColors.homePrimaryText),
      decoration: const InputDecoration(
        hintText: 'Cari orang atau temuan musik',
      ),
      onSubmitted: (query) => Navigator.of(context).pop(query),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('BATAL'),
      ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(_controller.text),
        child: const Text('CARI'),
      ),
    ],
  );
}

class _CircleItem extends StatelessWidget {
  const _CircleItem({
    required this.label,
    required this.onTap,
    this.avatar,
    this.create = false,
  });
  final String label;
  final String? avatar;
  final bool create;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 64,
    height: 66,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (create)
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.homeSurface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: AppColors.homeBorder),
              ),
              child: const Icon(
                Icons.add,
                color: AppColors.homeAccent,
                size: 22,
              ),
            )
          else
            AppAvatar(assetPath: avatar, size: 42),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(10, AppColors.homeSecondaryText),
          ),
        ],
      ),
    ),
  );
}

class _FeedTabButton extends StatelessWidget {
  const _FeedTabButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? AppColors.subtle : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadii.medium),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text(
              label,
              style: _text(
                14,
                selected ? AppColors.primaryText : AppColors.secondaryText,
                weight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _CommunityPostCard extends StatelessWidget {
  const _CommunityPostCard({
    super.key,
    required this.post,
    required this.liked,
    required this.commentCount,
    required this.onLike,
    required this.onComment,
    required this.onShare,
  });
  final CommunityPost post;
  final bool liked;
  final int commentCount;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) => AppSurfaceCard(
    padding: EdgeInsets.zero,
    radius: AppRadii.extraLarge,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 12),
          child: Row(
            children: [
              AppAvatar(assetPath: post.avatarAsset, size: 42),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author,
                      style: _text(
                        14,
                        AppColors.homePrimaryText,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      post.timestamp,
                      style: _text(12, AppColors.homeSecondaryText),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.subtle,
                    borderRadius: BorderRadius.circular(AppRadii.full),
                  ),
                  child: Text(
                    post.category,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _text(
                      9,
                      AppColors.primaryText,
                      weight: FontWeight.w700,
                      letterSpacing: .5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (post.mediaAsset != null)
          ClipRRect(
            child: AspectRatio(
              aspectRatio: switch (post.kind) {
                CommunityPostKind.album => 1.65,
                CommunityPostKind.concert => 1.78,
                CommunityPostKind.collection => 2.35,
                CommunityPostKind.thought => 2.0,
              },
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(post.mediaAsset!, fit: BoxFit.cover),
                  if (post.mediaTitle != null)
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(12, 25, 12, 10),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              AppColors.artworkScrim,
                            ],
                          ),
                        ),
                        child: Text(
                          post.mediaTitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: _editorial(19, AppColors.primaryText),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
          child: Text(
            post.caption,
            style: _text(14, AppColors.homePrimaryText).copyWith(height: 1.5),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Row(
            children: [
              TextButton.icon(
                key: ValueKey('community-like-${post.id}'),
                onPressed: onLike,
                icon: Icon(
                  liked ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: liked
                      ? AppColors.primary
                      : AppColors.homeSecondaryText,
                ),
                label: Text(
                  '${post.likes + (liked ? 1 : 0)}',
                  style: _text(
                    11,
                    liked
                        ? AppColors.homePrimaryText
                        : AppColors.homeSecondaryText,
                  ),
                ),
              ),
              TextButton.icon(
                key: ValueKey('community-comment-${post.id}'),
                onPressed: onComment,
                icon: const Icon(Icons.chat_bubble_outline, size: 17),
                label: Text('$commentCount'),
              ),
              const Spacer(),
              IconButton(
                key: ValueKey('community-share-${post.id}'),
                tooltip: 'Salin untuk dibagikan',
                onPressed: onShare,
                icon: const Icon(Icons.ios_share_outlined, size: 18),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

TextStyle _text(
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
  double letterSpacing = 0,
}) => GoogleFonts.spaceGrotesk(
  fontSize: size,
  letterSpacing: letterSpacing,
  fontWeight: weight,
  color: color,
);

TextStyle _editorial(double size, Color color) => GoogleFonts.oswald(
  fontSize: size,
  fontWeight: FontWeight.w600,
  color: color,
  height: 1.1,
);
