import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Circular profile image shared by profile, composer, and reply surfaces.
/// Local bytes take precedence so an unsynced profile photo is still visible.
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    required this.size,
    required this.displayName,
    this.avatarBytes,
    this.avatarUrl,
    this.fallback,
    super.key,
  });

  final double size;
  final String displayName;
  final Uint8List? avatarBytes;
  final String? avatarUrl;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final bytes = avatarBytes;
    final uri = Uri.tryParse(avatarUrl?.trim() ?? '');
    final image = bytes != null && bytes.isNotEmpty
        ? Image.memory(
            bytes,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallback(),
          )
        : uri?.scheme == 'https' || uri?.scheme == 'http'
        ? Image.network(
            avatarUrl!,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => _fallback(),
          )
        : uri?.scheme == 'data'
        ? _dataImage(uri!)
        : _fallback();

    return CircleAvatar(
      radius: size / 2,
      backgroundColor: const Color(0xFFF1EEE8),
      child: ClipOval(child: SizedBox(width: size, height: size, child: image)),
    );
  }

  Widget _dataImage(Uri uri) {
    try {
      final data = UriData.fromUri(uri);
      final bytes = data.contentAsBytes();
      return Image.memory(
        bytes,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(),
      );
    } on FormatException {
      return _fallback();
    }
  }

  Widget _fallback() => Center(
    child: fallback ?? Text(_initials(displayName)),
  );

  static String _initials(String value) => value.trim().isEmpty
      ? '♪'
      : value
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((part) => part[0])
            .join()
            .toUpperCase();
}
