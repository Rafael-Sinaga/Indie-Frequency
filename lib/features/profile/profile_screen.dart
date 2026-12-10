import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../../core/auth/auth_gate.dart';
import '../../core/supabase/supabase_service.dart';
import '../onboarding/onboarding_preferences.dart';
import '../discover/data/demo_artist_data.dart';
import '../concerts/data/concert_demo_data.dart';
import '../concerts/data/demo_booking_store.dart';
import '../onboarding/local_auth_store.dart';
import 'data/local_profile_store.dart';
import 'data/local_collection_data.dart';
import '../../shared/widgets/editorial_refresh_wrapper.dart';
import '../../shared/widgets/catalog_music_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _store = LocalProfileStore();
  late Future<Map<String, dynamic>> _profile;
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    _profile = _store.load();
    _loadAvatar();
    _store.loadSavedCommunityMusicPosts();
  }

  Future<void> _loadAvatar() async {
    final bytes = await _store.loadAvatarBytes();
    if (!mounted) return;
    setState(() => _avatarBytes = bytes);
  }

  Future<void> _handleRefresh() async {
    if (SupabaseService.isAvailable && SupabaseService.currentUser != null) {
      await _store.syncFromRemote();
    }
    await _store.refresh();
    final nextProfile = await _store.load();
    final bytes = await _store.loadAvatarBytes();
    await DemoBookingStore().getBookings();
    if (!mounted) return;
    setState(() {
      _profile = Future.value(nextProfile);
      _avatarBytes = bytes;
    });
  }

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) {
      await _handleRefresh();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    body: SafeArea(
      bottom: false,
      child: FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          final isGuest =
              SupabaseService.currentUser == null &&
              LocalProfileStore.isGuestSessionActive;
          final profile = snapshot.data ??
              (isGuest
                  ? LocalProfileStore.guestDefaults
                  : LocalProfileStore.defaults);
          final name = profile['name'] as String? ??
              (isGuest ? 'Tamu Indie' : 'Indie Listener');
          final username = profile['username'] as String? ??
              (isGuest ? '@guest' : '@listener');
          final bio = isGuest ? '' : profile['bio'] as String? ?? '';
          final genres =
              (profile['genres'] as List?)
                  ?.whereType<String>()
                  .where((genre) => genre.trim().isNotEmpty)
                  .toList() ??
              const <String>[];
          return EditorialRefreshWrapper(
            onRefresh: _handleRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                22,
                20,
                MediaQuery.of(context).padding.bottom + 96,
              ),
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: Text('PROFIL', style: _display(38))),
                    IconButton(
                      tooltip: 'Edit profil',
                      onPressed: () {
                        if (!requireAuthPrompt(
                          context,
                          redirectTo: RouteNames.profileEdit,
                        )) {
                          return;
                        }
                        _open(RouteNames.profileEdit);
                      },
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.homeAccent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: _panel(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: isGuest || _avatarBytes == null
                                ? Container(
                                    key: const ValueKey('profile-guest-avatar'),
                                    width: 76,
                                    height: 76,
                                    color: AppColors.lightElevated,
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.person_outline_rounded,
                                      size: 34,
                                      color: AppColors.warm900,
                                    ),
                                  )
                                : Image.memory(
                                    _avatarBytes!,
                                    width: 76,
                                    height: 76,
                                    fit: BoxFit.cover,
                                  ),
                          ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(name, style: _display(25)),
                              Text(
                                username,
                                style: _body(13, AppColors.homeSecondaryText),
                              ),
                              const SizedBox(height: 7),
                              Text(
                                SupabaseService.currentUser != null
                                    ? 'Profil tersinkron dengan akunmu.'
                                    : LocalProfileStore.isGuestSessionActive
                                    ? 'Mode tamu · tersimpan di perangkat ini.'
                                    : 'Profil lokal di perangkat ini.',
                                style: _eyebrow(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (bio.trim().isNotEmpty) ...[
                      Text(
                        bio,
                        style: _body(13, AppColors.homeSecondaryText),
                      ),
                      const SizedBox(height: 9),
                    ],
                    if (genres.isEmpty)
                      Text(
                        'Belum ada preferensi genre.',
                        style: _body(12, AppColors.homeSecondaryText),
                      )
                    else
                      SizedBox(
                        height: 34,
                        width: double.infinity,
                        child: SingleChildScrollView(
                          key: const ValueKey('profile-genre-scroll'),
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (
                                var index = 0;
                                index < genres.length;
                                index++
                              ) ...[
                                if (index > 0) const SizedBox(width: 8),
                                _GenreBadge(label: genres[index]),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (SupabaseService.currentUser != null)
                      TextButton.icon(
                        onPressed: () async {
                          await SupabaseService.client!.auth.signOut();
                          await LocalAuthStore().signOut();
                          await _store.clearGuestMode();
                          OnboardingPreferences.resetForNewSession();
                          if (context.mounted) {
                            context.go(RouteNames.welcome);
                          }
                        },
                        icon: const Icon(Icons.logout),
                        label: const Text('Keluar dari akun'),
                      )
                    else
                      TextButton.icon(
                        onPressed: () async {
                          await _store.clearGuestMode();
                          await LocalAuthStore().signOut();
                          OnboardingPreferences.resetForNewSession();
                          if (context.mounted) {
                            context.go(RouteNames.loginPath(RouteNames.home));
                          }
                        },
                        icon: const Icon(Icons.login),
                        label: const Text('Login / Daftar'),
                      ),
                  ],
                ),
              ),
              ValueListenableBuilder<int>(
                valueListenable: LocalProfileStore.revision,
                builder: (context, _, _) => FutureBuilder<List<String>>(
                  future: _store.loadFollowedArtistNames(),
                  builder: (context, state) {
                    final seen = <String>{};
                    final artists = (state.data ?? const <String>[])
                        .where((name) {
                          final normalized = name.trim().toLowerCase();
                          return normalized.isNotEmpty &&
                              seen.add(normalized);
                        })
                        .toList(growable: false);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 18),
                        _sectionTitle('ARTIS DIIKUTI'),
                        const SizedBox(height: 8),
                        if (artists.isEmpty)
                          Text(
                            'Artis yang diikuti akan muncul di sini.',
                            style: _body(12, AppColors.homeSecondaryText),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: artists.map((name) {
                              final artist =
                                  demoArtistProfiles[name.trim().toLowerCase()];
                              final displayName =
                                  artist?.name ?? _formatArtistName(name);
                              final genre = artist?.genre ?? 'Artis indie';
                              return InkWell(
                                key: ValueKey(
                                  'profile-followed-artist-${name.trim().toLowerCase()}',
                                ),
                                borderRadius: BorderRadius.circular(999),
                                onTap: () => context.push(
                                  '${RouteNames.artistDetails}?name=${Uri.encodeQueryComponent(displayName)}&genre=${Uri.encodeQueryComponent(genre)}',
                                ),
                                child: Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    7,
                                    6,
                                    12,
                                    6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.homeSurface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: AppColors.homeBorder,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 14,
                                        backgroundColor:
                                            AppColors.brandSubtleLight,
                                        backgroundImage: artist?.imageUrl?.trim().isNotEmpty ?? false
                                            ? NetworkImage(artist!.imageUrl!)
                                            : null,
                                        child: artist?.imageUrl?.trim().isNotEmpty ?? false
                                            ? null
                                            : Text(
                                                _artistInitials(displayName),
                                                style: _body(
                                                  9,
                                                  AppColors.primary,
                                                  weight: FontWeight.w700,
                                                ),
                                              ),
                                      ),
                                      const SizedBox(width: 8),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 180,
                                        ),
                                        child: Text(
                                          displayName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _body(
                                            12,
                                            AppColors.homePrimaryText,
                                            weight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 16,
                                        color: AppColors.homeAccent,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(growable: false),
                          ),
                      ],
                    );
                  },
                ),
              ),
              ValueListenableBuilder<List<Map<String, dynamic>>>(
                valueListenable: LocalProfileStore.savedCommunityMusicPosts,
                builder: (context, savedPosts, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 18),
                    _sectionTitle('MUSIK & POSTINGAN TERSIMPAN'),
                    const SizedBox(height: 8),
                    if (savedPosts.isEmpty)
                      Text(
                        'Musik dan postingan yang disimpan akan muncul di sini.',
                        style: _body(12, AppColors.homeSecondaryText),
                      )
                    else
                      for (final post in savedPosts)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: _SavedCommunityPostTile(
                            post: post,
                            onRemove: () async {
                              if (!requireAuthPrompt(context)) return;
                              await _store.setCommunityMusicPostSaved(
                                post,
                                saved: false,
                              );
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(
                                  const SnackBar(
                                    content: Text('Dihapus dari Simpanan'),
                                  ),
                                );
                            },
                          ),
                        ),
                  ],
                ),
              ),
              FutureBuilder<List<String>>(
                future: _store.loadSavedCollectionNames(),
                builder: (context, state) {
                  final saved = state.data ?? const <String>[];
                  final collections = localMusicCollections
                      .where((item) => saved.contains(item.name))
                      .take(2);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 18),
                      _sectionTitle('KOLEKSI TERSIMPAN'),
                      const SizedBox(height: 8),
                      if (saved.isEmpty)
                        Text(
                          'Belum ada koleksi tersimpan.',
                          style: _body(12, AppColors.homeSecondaryText),
                        )
                      else
                        for (final collection in collections)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              collection.name,
                              style: _body(
                                13,
                                AppColors.homePrimaryText,
                                weight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${collection.genre} · ${collection.itemCount} pilihan',
                              style: _body(11, AppColors.homeSecondaryText),
                            ),
                            onTap: () => context.push(
                              RouteNames.collectionDetailPath(collection.id),
                            ),
                          ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),
              _sectionTitle('KOLEKSI'),
              const SizedBox(height: 9),
              _MenuTile(
                icon: Icons.library_music_outlined,
                title: 'Koleksi tersimpan',
                subtitle: 'Lihat dan simpan koleksi publik',
                onTap: () => _open(RouteNames.savedCollections),
              ),
            ],
          ),
        );
        },
      ),
    ),
  );
}

class _SavedCommunityPostTile extends StatelessWidget {
  const _SavedCommunityPostTile({
    required this.post,
    required this.onRemove,
  });

  final Map<String, dynamic> post;
  final VoidCallback onRemove;

  String _textValue(String key) => post[key]?.toString() ?? '';

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.homeBorder),
    ),
    child: ListTile(
      key: ValueKey('profile-saved-music-${_textValue('postId')}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 54,
          height: 54,
          child: post['isCatalogTrack'] == true
              ? CatalogArtwork(
                  url: _textValue('coverAsset'),
                  label: _textValue('title'),
                  fit: BoxFit.cover,
                )
              : Image.asset(
                  _textValue('coverAsset'),
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                ),
        ),
      ),
      title: Text(
        _textValue('title'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _body(13, AppColors.homePrimaryText, weight: FontWeight.w700),
      ),
      subtitle: Text(
        '${_textValue('subtitle')} • ${_textValue('sharedByHandle')}\n${_textValue('meta')}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: _body(10, AppColors.homeSecondaryText),
      ),
      trailing: IconButton(
        key: ValueKey('profile-unsave-music-${_textValue('postId')}'),
        tooltip: 'Hapus dari simpanan',
        onPressed: onRemove,
        icon: const Icon(Icons.bookmark_rounded, color: AppColors.crimson),
      ),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        backgroundColor: AppColors.homeSurface,
        showDragHandle: true,
        builder: (context) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_textValue('title'), style: _display(24)),
                const SizedBox(height: 4),
                Text(
                  '${_textValue('subtitle')} • ${_textValue('sharedByHandle')}',
                  style: _body(12, AppColors.homeSecondaryText),
                ),
                const SizedBox(height: 10),
                Text(_textValue('caption'), style: _body(13, AppColors.homePrimaryText)),
                const SizedBox(height: 8),
                Text(_textValue('meta'), style: _eyebrow()),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const _genreOptions = [
    'Psych Rock',
    'Dream Pop',
    'Alternative Folk',
    'Indie Rock',
    'Indie Pop',
    'Post-punk',
    'Electronic',
    'Lo-fi',
  ];
  static const _artistOptions = [
    'Low Hums',
    'Soren',
    'Ellis Wren',
    'Kai Noir',
    'Mara Vane',
  ];

  final _formKey = GlobalKey<FormState>();
  final _store = LocalProfileStore();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _location = TextEditingController();
  Map<String, dynamic> _profile = {};
  final Set<String> _selectedGenres = {};
  final Set<String> _selectedArtists = {};
  Uint8List? _avatarBytes;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (SupabaseService.currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        requireAuthPrompt(context, redirectTo: RouteNames.profileEdit);
        context.go(RouteNames.profile);
      });
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final value = await _store.load();
    final avatarBytes = await _store.loadAvatarBytes();
    if (!mounted) return;
    _applyProfile(value);
    setState(() {
      _avatarBytes = avatarBytes;
      _loading = false;
    });
    _refreshProfileInBackground();
  }

  void _applyProfile(Map<String, dynamic> value) {
    _profile = value;
    _name.text = value['name'] as String;
    _username.text = value['username'] as String;
    _bio.text = value['bio'] as String;
    _location.text = value['location'] as String? ?? '';
    _selectedGenres
      ..clear()
      ..addAll((value['genres'] as List?)?.whereType<String>() ?? const []);
    _selectedArtists
      ..clear()
      ..addAll(
        (value['favoriteArtists'] as List?)?.whereType<String>() ?? const [],
      );
  }

  Future<void> _refreshProfileInBackground() async {
    if (!SupabaseService.isAvailable || SupabaseService.currentUser == null) {
      return;
    }
    try {
      final value = await _store.syncFromRemote().timeout(
        const Duration(seconds: 5),
      );
      if (!mounted || _saving) return;
      setState(() => _applyProfile(value));
    } catch (_) {
      // Local profile remains available when the network is slow or unavailable.
    }
  }

  Future<void> _pickAvatar(ImageSource source) async {
    try {
      final file = await ImagePicker().pickImage(
        source: kIsWeb && source == ImageSource.camera
            ? ImageSource.gallery
            : source,
        maxWidth: 720,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() => _avatarBytes = bytes);
    } catch (_) {
      if (mounted) {
        _showProfileToast(
          context,
          'Tidak dapat membuka pemilih foto pada perangkat ini.',
          isError: true,
        );
      }
    }
  }

  void _showAvatarPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.homeSurface,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sectionTitle('UBAH FOTO PROFIL'),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _pickAvatar(ImageSource.gallery);
                },
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Pilih dari Galeri'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _pickAvatar(ImageSource.camera);
                },
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Ambil Foto dengan Kamera'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _bio.dispose();
    _location.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!requireAuthPrompt(context, redirectTo: RouteNames.profileEdit)) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    _profile['name'] = _name.text.trim();
    _profile['username'] = _username.text.trim().startsWith('@')
        ? _username.text.trim()
        : '@${_username.text.trim()}';
    _profile['bio'] = _bio.text.trim();
    _profile['location'] = _location.text.trim();
    _profile['genres'] = _selectedGenres.toList();
    _profile['favoriteArtists'] = _selectedArtists.toList();
    var localSaved = false;
    var cloudSyncFailed = false;
    try {
      await _store.save(_profile);
      localSaved = true;
      if (_avatarBytes != null) {
        await _store.saveAvatarBytes(_avatarBytes!);
      }
      if (SupabaseService.isAvailable && SupabaseService.currentUser != null) {
        try {
          await SupabaseService.saveProfile(_profile).timeout(
            const Duration(seconds: 6),
          );
        } catch (_) {
          cloudSyncFailed = true;
        }
      }
    } catch (_) {
      if (mounted) {
        _showProfileToast(
          context,
          'Profil belum berhasil disimpan. Coba lagi.',
          isError: true,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted || !localSaved) return;
    if (cloudSyncFailed) {
      _showProfileToast(
        context,
        'Profil tersimpan di perangkat, tetapi sinkronisasi cloud gagal.',
        isError: true,
      );
      return;
    }
    _showProfileToast(
      context,
      SupabaseService.currentUser == null
          ? 'Profil tersimpan di perangkat ini.'
          : 'Profil tersimpan dan disinkronkan.',
    );
    if (mounted) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) => _ProfileFormScaffold(
    title: 'EDIT PROFIL',
    loading: _loading,
    onSave: _saving ? null : _save,
    children: [
      Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: _panel(),
              child: Column(
                children: [
                  Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      CircleAvatar(
                        radius: 46,
                        backgroundColor: AppColors.homeSurface,
                        child:
                            SupabaseService.currentUser != null &&
                                _avatarBytes != null
                            ? ClipOval(
                                child: Image.memory(
                                  _avatarBytes!,
                                  width: 92,
                                  height: 92,
                                  fit: BoxFit.cover,
                                ),
                              )
                            : const Icon(
                                Icons.person_outline_rounded,
                                color: AppColors.homeSecondaryText,
                                size: 38,
                              ),
                      ),
                      Material(
                        color: AppColors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          key: const ValueKey('edit-profile-avatar-button'),
                          customBorder: const CircleBorder(),
                          onTap: _showAvatarPicker,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              Icons.camera_alt_outlined,
                              size: 16,
                              color: Color(0xFFFFFAF6),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _showAvatarPicker,
                    child: const Text('Ganti foto profil'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: _panel(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('IDENTITAS'),
                  const SizedBox(height: 14),
                  _FormField(
                    controller: _name,
                    label: 'Nama tampilan',
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _FormField(
                    controller: _username,
                    label: 'Nama pengguna',
                    validator: (value) =>
                        value == null ||
                            value.trim().isEmpty ||
                            value.trim() == '@'
                        ? 'Nama pengguna wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  _FormField(controller: _location, label: 'Lokasi'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bio,
                    maxLines: 3,
                    maxLength: 160,
                    style: _body(14, AppColors.homePrimaryText),
                    decoration: const InputDecoration(labelText: 'Bio'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: _panel(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('GENRE FAVORIT'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final genre in _genreOptions)
                        FilterChip(
                          label: Text(genre),
                          selected: _selectedGenres.contains(genre),
                          showCheckmark: false,
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _selectedGenres.add(genre);
                            } else {
                              _selectedGenres.remove(genre);
                            }
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _sectionTitle('ARTIS FAVORIT'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final artist in _artistOptions)
                        FilterChip(
                          label: Text(artist),
                          selected: _selectedArtists.contains(artist),
                          showCheckmark: false,
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _selectedArtists.add(artist);
                            } else {
                              _selectedArtists.remove(artist);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Perubahan profil tersimpan di perangkat ini.',
              textAlign: TextAlign.center,
              style: _body(12, AppColors.homeSecondaryText),
            ),
          ],
        ),
      ),
    ],
  );
}

class EditMusicPreferencesScreen extends StatefulWidget {
  const EditMusicPreferencesScreen({super.key});
  @override
  State<EditMusicPreferencesScreen> createState() =>
      _EditMusicPreferencesScreenState();
}

class _EditMusicPreferencesScreenState
    extends State<EditMusicPreferencesScreen> {
  static const _allGenres = [
    'Psych Rock',
    'Dream Pop',
    'Alternative Folk',
    'Indie Rock',
    'Metal',
    'Electronic',
    'Jazz',
    'Indie Pop',
    'Post-punk',
    'Lo-fi',
  ];
  final _store = LocalProfileStore();
  Map<String, dynamic> _profile = {};
  final Set<String> _selected = {};
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await _store.load();
    if (!mounted) return;
    _profile = value;
    _selected.addAll((value['genres'] as List).cast<String>());
    setState(() => _loading = false);
  }

  Future<void> _save() async {
    _profile['genres'] = _selected.toList();
    try {
      await _store.save(_profile);
      if (!mounted) return;
      _showProfileToast(context, 'Preferensi lokal tersimpan.');
      context.pop();
    } catch (_) {
      if (mounted) {
        _showProfileToast(
          context,
          'Preferensi belum berhasil disimpan. Coba lagi.',
          isError: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => _ProfileFormScaffold(
    title: 'PREFERENSI MUSIK',
    loading: _loading,
    onSave: _save,
    children: [
      Text(
        'Genre yang ingin kamu temukan',
        style: _body(16, AppColors.homePrimaryText, weight: FontWeight.w700),
      ),
      const SizedBox(height: 5),
      Text(
        'Pilih satu atau lebih. Pilihan ini hanya tersimpan pada perangkat ini.',
        style: _body(12, AppColors.homeSecondaryText),
      ),
      const SizedBox(height: 16),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _allGenres
            .map(
              (genre) => FilterChip(
                label: Text(genre),
                selected: _selected.contains(genre),
                onSelected: (value) => setState(() {
                  if (value) {
                    _selected.add(genre);
                  } else {
                    _selected.remove(genre);
                  }
                }),
                selectedColor: AppColors.homeAccent.withValues(alpha: .18),
                checkmarkColor: AppColors.homeAccent,
                backgroundColor: AppColors.homeSurface,
                side: BorderSide(
                  color: _selected.contains(genre)
                      ? AppColors.homeAccent
                      : AppColors.homeBorder,
                ),
                labelStyle: _body(
                  12,
                  _selected.contains(genre)
                      ? AppColors.homeAccent
                      : AppColors.homePrimaryText,
                ),
              ),
            )
            .toList(),
      ),
    ],
  );
}

class MyTicketsScreen extends StatefulWidget {
  const MyTicketsScreen({super.key});
  @override
  State<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends State<MyTicketsScreen> {
  late Future<List<ConcertBooking>> _bookings;

  @override
  void initState() {
    super.initState();
    if (SupabaseService.currentUser == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        requireAuthPrompt(context, redirectTo: RouteNames.myTickets);
        context.go(RouteNames.home);
      });
      _bookings = Future.value(const <ConcertBooking>[]);
    } else {
      _bookings = DemoBookingStore().getBookings();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: _profileAppBar(context, 'TIKET SAYA'),
    body: SafeArea(
      child: FutureBuilder<List<ConcertBooking>>(
        future: _bookings,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.homeAccent),
            );
          }
          final bookings = snapshot.data ?? const <ConcertBooking>[];
          if (bookings.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.confirmation_number_outlined,
                      size: 52,
                      color: AppColors.homeAccent,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Belum ada pesanan.',
                      style: _body(
                        16,
                        AppColors.homePrimaryText,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Pesanan yang tersimpan akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: _body(12, AppColors.homeSecondaryText),
                    ),
                    const SizedBox(height: 14),
                    TextButton(
                      onPressed: () => context.go(RouteNames.concerts),
                      child: const Text('JELAJAHI KONSER'),
                    ),
                  ],
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              for (final booking in bookings)
                Builder(
                  builder: (context) {
                    final event = concertById(booking.concertId);
                    if (event == null) return const SizedBox.shrink();
                    return Card(
                      color: AppColors.homeSurface,
                      child: ListTile(
                        key: ValueKey('booking-${booking.id}'),
                        onTap: () => context.push(
                          RouteNames.ticketDetailPath(booking.id),
                        ),
                        leading: const Icon(
                          Icons.confirmation_number_outlined,
                          color: AppColors.homeAccent,
                        ),
                        title: Text(
                          event.title,
                          style: _body(
                            14,
                            AppColors.homePrimaryText,
                            weight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          ' x ${formatRupiah(booking.unitPrice)} · ${formatRupiah(booking.total)}\nBelum terverifikasi',
                          style: _body(11, AppColors.homeSecondaryText),
                        ),
                        isThreeLine: true,
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.homeSecondaryText,
                        ),
                      ),
                    );
                  },
                ),
            ],
          );
        },
      ),
    ),
  );
}

class SavedCollectionsScreen extends StatefulWidget {
  const SavedCollectionsScreen({super.key});
  @override
  State<SavedCollectionsScreen> createState() => _SavedCollectionsScreenState();
}

class _SavedCollectionsScreenState extends State<SavedCollectionsScreen> {
  Set<String> _saved = {};
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _saved =
          (prefs.getStringList(LocalProfileStore.savedCollectionsKey) ?? [])
              .toSet();
      _loading = false;
    });
  }

  Future<void> _toggle(String name) async {
    if (!requireAuthPrompt(context)) return;
    final next = {..._saved};
    if (!next.add(name)) next.remove(name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      LocalProfileStore.savedCollectionsKey,
      next.toList(),
    );
    if (mounted) setState(() => _saved = next);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: _profileAppBar(context, 'KOLEKSI TERSIMPAN'),
    body: _loading
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.homeAccent),
          )
        : ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text('KOLEKSI PUBLIK', style: _eyebrow()),
              const SizedBox(height: 6),
              Text(
                'Simpan koleksi yang ingin kamu kunjungi kembali.',
                style: _body(12, AppColors.homeSecondaryText),
              ),
              const SizedBox(height: 14),
              if (_saved.isEmpty ||
                  !localMusicCollections.any(
                    (item) => _saved.contains(item.name),
                  ))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'Belum ada koleksi tersimpan. Jelajahi koleksi untuk menyimpannya di sini.',
                    style: _body(12, AppColors.homeSecondaryText),
                  ),
                ),
              for (final collection in localMusicCollections.where(
                (item) => _saved.contains(item.name),
              ))
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Container(
                    decoration: _panel(),
                    child: ListTile(
                      onTap: () => context.push(
                        RouteNames.collectionDetailPath(collection.id),
                      ),
                      leading: const Icon(
                        Icons.library_music_outlined,
                        color: AppColors.homeAccent,
                      ),
                      title: Text(
                        collection.name,
                        style: _body(
                          14,
                          AppColors.homePrimaryText,
                          weight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${collection.owner} · ${collection.genre} · ${collection.itemCount} pilihan',
                        style: _body(11, AppColors.homeSecondaryText),
                      ),
                      trailing: IconButton(
                        tooltip: _saved.contains(collection.name)
                            ? 'Hapus dari tersimpan'
                            : 'Simpan koleksi',
                        onPressed: () => _toggle(collection.name),
                        icon: Icon(
                          _saved.contains(collection.name)
                              ? Icons.bookmark
                              : Icons.bookmark_add_outlined,
                          color: AppColors.homeAccent,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
  );
}

class _GenreBadge extends StatelessWidget {
  const _GenreBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    key: ValueKey('profile-genre-$label'),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: AppColors.homeAccent.withValues(alpha: .72)),
    ),
    child: Text(
      label,
      maxLines: 1,
      style: _body(11, AppColors.homePrimaryText, weight: FontWeight.w600),
    ),
  );
}

void _showProfileToast(
  BuildContext context,
  String message, {
  bool isError = false,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: (isError ? AppColors.error : AppColors.homeAccent)
                .withValues(alpha: .65),
          ),
        ),
        backgroundColor: AppColors.homeSurface,
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: isError ? AppColors.error : AppColors.homeAccent,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: _body(13, AppColors.homePrimaryText)),
            ),
          ],
        ),
      ),
    );
}

class _ProfileFormScaffold extends StatelessWidget {
  const _ProfileFormScaffold({
    required this.title,
    required this.loading,
    required this.onSave,
    required this.children,
  });
  final String title;
  final bool loading;
  final VoidCallback? onSave;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: _profileAppBar(
      context,
      title,
      action: TextButton(
        onPressed: loading ? null : onSave,
        child: const Text('SIMPAN'),
      ),
    ),
    body: SafeArea(
      child: loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.homeAccent),
            )
          : ListView(padding: const EdgeInsets.all(20), children: children),
    ),
  );
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    this.validator,
  });
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  @override
  Widget build(BuildContext context) => TextFormField(
    key: ValueKey('profile-field-$label'),
    controller: controller,
    validator: validator,
    style: _body(14, AppColors.homePrimaryText),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: _body(12, AppColors.homeSecondaryText),
      filled: true,
      fillColor: AppColors.homeSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.homeBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: const BorderSide(color: AppColors.homeBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.homeAccent),
      ),
    ),
  );
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AppPressScale(
    child: Material(
      color: AppColors.homeSurface,
      borderRadius: BorderRadius.circular(3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(3),
        child: ListTile(
          key: ValueKey('profile-menu-$title'),
          leading: Icon(icon, color: AppColors.homeAccent),
          title: Text(
            title,
            style: _body(
              14,
              AppColors.homePrimaryText,
              weight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: _body(11, AppColors.homeSecondaryText),
          ),
          trailing: const Icon(
            Icons.chevron_right,
            color: AppColors.homeSecondaryText,
          ),
        ),
      ),
    ),
  );
}

AppBar _profileAppBar(BuildContext context, String title, {Widget? action}) =>
    AppBar(
      backgroundColor: AppColors.homeBackground,
      foregroundColor: AppColors.homePrimaryText,
      title: Text(
        title,
        style: _body(13, AppColors.homePrimaryText, weight: FontWeight.w700),
      ),
      actions: action == null ? null : [action],
      leading: AppPressScale(
        child: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: 'Kembali',
        ),
      ),
    );
BoxDecoration _panel() => BoxDecoration(
  color: AppColors.homeSurface,
  borderRadius: BorderRadius.circular(20),
  border: Border.all(color: AppColors.homeBorder),
);
Text _sectionTitle(String value) => Text(
  value,
  style: GoogleFonts.oswald(
    fontSize: 19,
    fontWeight: FontWeight.w600,
    color: AppColors.homePrimaryText,
  ),
);
TextStyle _display(double size) => GoogleFonts.oswald(
  fontSize: size,
  height: 1.08,
  fontWeight: FontWeight.w600,
  color: AppColors.homePrimaryText,
);
TextStyle _body(
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
}) =>
    GoogleFonts.spaceGrotesk(fontSize: size, color: color, fontWeight: weight);
String _formatArtistName(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .map(
      (part) => part.isEmpty
          ? part
          : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');

String _artistInitials(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((part) => part.isNotEmpty)
    .take(2)
    .map((part) => part[0].toUpperCase())
    .join();

TextStyle _eyebrow() =>
    _body(10, AppColors.homeAccent, weight: FontWeight.w700);
