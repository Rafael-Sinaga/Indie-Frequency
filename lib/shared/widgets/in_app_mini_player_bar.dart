import 'package:flutter/material.dart';

import '../../core/services/in_app_audio_player_service.dart';

class InAppMiniPlayerBar extends StatelessWidget {
  const InAppMiniPlayerBar({super.key});

  static const _surface = Color(0xFFFFFDF9);
  static const _ink = Color(0xFF181615);
  static const _red = Color(0xFFC42537);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: InAppAudioPlayerService.instance,
    builder: (context, _) {
      final player = InAppAudioPlayerService.instance;
      final track = player.currentTrack;
      if (track == null) return const SizedBox.shrink();
      final totalMs = player.duration.inMilliseconds;
      final progress = totalMs <= 0
          ? 0.0
          : (player.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
      return Container(
        decoration: const BoxDecoration(
          color: _surface,
          border: Border(top: BorderSide(color: Color(0x1A181615))),
        ),
        padding: const EdgeInsets.fromLTRB(14, 9, 10, 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: _Artwork(url: track.artworkUrl, label: track.title),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w700)),
                      Text(track.artist, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: _ink, fontSize: 11)),
                      if (player.errorMessage != null)
                        Text(player.errorMessage!, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: _red, fontSize: 9)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: player.isPlaying ? 'Jeda' : 'Putar',
                  onPressed: player.isLoading ? null : player.togglePlayPause,
                  color: _red,
                  icon: Icon(player.isLoading ? Icons.hourglass_top_rounded : player.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                ),
                IconButton(
                  tooltip: 'Tutup pemutar',
                  onPressed: player.stopAndClose,
                  color: _ink,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            SizedBox(
              height: 16,
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 2,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4),
                  overlayShape: SliderComponentShape.noOverlay,
                  activeTrackColor: _red,
                  inactiveTrackColor: const Color(0x1A181615),
                  thumbColor: _red,
                ),
                child: Slider(
                  min: 0,
                  max: totalMs > 0 ? totalMs.toDouble() : 1,
                  value: totalMs > 0 ? (progress * totalMs).clamp(0, totalMs).toDouble() : 0,
                  onChanged: totalMs > 0 ? (value) => player.seek(Duration(milliseconds: value.round())) : null,
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _Artwork extends StatelessWidget {
  const _Artwork({required this.url, required this.label});
  final String? url;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (url?.trim().isNotEmpty != true) {
      final initials = label.trim().isEmpty
          ? '♫'
          : label.trim().split(RegExp(r'\s+')).take(2).map((part) => part[0]).join().toUpperCase();
      return ColoredBox(
        color: const Color(0xFFF1EEE8),
        child: Center(
          child: Text(initials, style: const TextStyle(color: Color(0xFF55504C), fontWeight: FontWeight.w700, fontSize: 12)),
        ),
      );
    }
    return Image.network(url!, fit: BoxFit.cover,
      errorBuilder: (_, _, _) => ColoredBox(
        color: const Color(0xFFF1EEE8),
        child: Center(child: Text(label.trim().isEmpty ? '♫' : label.trim().substring(0, 1).toUpperCase(), style: const TextStyle(color: Color(0xFF55504C), fontWeight: FontWeight.w700, fontSize: 12))),
      ),
    );
  }
}
