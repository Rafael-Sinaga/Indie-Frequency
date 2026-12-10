import 'package:flutter/material.dart';

import '../../core/auth/auth_gate.dart';
import '../../core/services/in_app_audio_player_service.dart';
import '../../features/profile/data/local_profile_store.dart';

class InAppMiniPlayerBar extends StatelessWidget {
  const InAppMiniPlayerBar({super.key});

  static const _surface = Color(0xFFFFFDF9);
  static const _ink = Color(0xFF181615);
  static const _red = Color(0xFFC42537);
  static const _hairline = Color(0x26181615);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: InAppAudioPlayerService.instance,
    builder: (context, _) {
      final player = InAppAudioPlayerService.instance;
      final track = player.currentTrack;
      if (track == null) return const SizedBox.shrink();
      final durationMs = player.duration.inMilliseconds;
      final positionMs = player.position.inMilliseconds.clamp(0, durationMs);
      final progress = durationMs == 0 ? 0.0 : positionMs / durationMs;
      return Material(
        color: _surface,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: _hairline)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 9, 8, 5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _PlayerArtwork(url: track.artworkUrl, title: track.title),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF655F5A),
                            fontSize: 11,
                            height: 1.2,
                          ),
                        ),
                        if (player.errorMessage != null)
                          Text(
                            player.errorMessage!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _red, fontSize: 9),
                          ),
                      ],
                    ),
                  ),
                  _PreferenceActions(track: track),
                  IconButton(
                    key: const ValueKey('mini-player-toggle'),
                    tooltip: player.isPlaying ? 'Jeda' : 'Putar',
                    onPressed: player.isLoading ? null : player.togglePlayPause,
                    color: _red,
                    icon: Icon(
                      player.isLoading
                          ? Icons.hourglass_top_rounded
                          : player.isPlaying
                          ? Icons.pause_circle_filled_rounded
                          : Icons.play_circle_fill_rounded,
                      size: 29,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('mini-player-close'),
                    tooltip: 'Tutup pemutar',
                    onPressed: player.stopAndClose,
                    color: _ink,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Text(
                      _time(Duration(milliseconds: positionMs)),
                      style: const TextStyle(
                        color: Color(0xFF655F5A),
                        fontSize: 9,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Expanded(
                    child: SizedBox(
                      height: 18,
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 2,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 4,
                          ),
                          overlayShape: SliderComponentShape.noOverlay,
                          activeTrackColor: _red,
                          inactiveTrackColor: const Color(0x26181615),
                          thumbColor: _red,
                        ),
                        child: Slider(
                          key: const ValueKey('mini-player-progress'),
                          min: 0,
                          max: durationMs > 0 ? durationMs.toDouble() : 1,
                          value: durationMs > 0 ? progress * durationMs : 0,
                          onChanged: durationMs > 0
                              ? (value) => player.seek(
                                  Duration(milliseconds: value.round()),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 34,
                    child: Text(
                      _time(player.duration),
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: Color(0xFF655F5A),
                        fontSize: 9,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  static String _time(Duration value) =>
      '${value.inMinutes}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';
}

class _PreferenceActions extends StatefulWidget {
  const _PreferenceActions({required this.track});
  final TrackItem track;

  @override
  State<_PreferenceActions> createState() => _PreferenceActionsState();
}

class _PreferenceActionsState extends State<_PreferenceActions> {
  @override
  void initState() {
    super.initState();
    LocalProfileStore().loadSavedCommunityMusicPosts();
  }

  Future<void> _setPreference({bool? liked, bool? saved}) async {
    if (!requireAuthPrompt(context)) return;
    await LocalProfileStore().setCatalogTrackPreference(
      widget.track,
      liked: liked,
      saved: saved,
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<List<Map<String, dynamic>>>(
    valueListenable: LocalProfileStore.savedCommunityMusicPosts,
    builder: (context, records, _) {
      final postId = 'catalog:${widget.track.id}';
      final record = records.where((entry) => entry['postId'] == postId).firstOrNull;
      final liked = record?['isLiked'] == true;
      final saved = record?['isSaved'] == true;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            key: const ValueKey('mini-player-like'),
            tooltip: liked ? 'Batalkan suka' : 'Sukai lagu',
            onPressed: () => _setPreference(liked: !liked),
            color: liked ? const Color(0xFFC42537) : const Color(0xFF181615),
            icon: Icon(liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 19),
          ),
          IconButton(
            key: const ValueKey('mini-player-save'),
            tooltip: saved ? 'Hapus dari koleksi' : 'Simpan ke koleksi',
            onPressed: () => _setPreference(saved: !saved),
            color: saved ? const Color(0xFFC42537) : const Color(0xFF181615),
            icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, size: 19),
          ),
        ],
      );
    },
  );
}

class _PlayerArtwork extends StatelessWidget {
  const _PlayerArtwork({required this.url, required this.title});
  final String? url;
  final String title;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 48,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: url?.trim().isNotEmpty == true
              ? Image.network(
                  url!,
                  width: 48,
                  height: 48,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : _fallback(),
                  errorBuilder: (_, _, _) => _fallback(),
                )
              : _fallback(),
        ),
        Positioned(
          right: -3,
          top: 13,
          child: IgnorePointer(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF181615),
                border: Border.all(color: const Color(0xFFFFFDF9), width: 2),
              ),
              child: Center(
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color(0xFFC42537),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _fallback() {
    final label = title.trim();
    final monogram = label.isEmpty
        ? '?'
        : label.split(RegExp(r'\s+')).take(2).map((part) => part[0]).join().toUpperCase();
    return ColoredBox(
      color: const Color(0xFFF1EEE8),
      child: Center(
        child: Text(
          monogram,
          style: const TextStyle(
            color: Color(0xFF55504C),
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
