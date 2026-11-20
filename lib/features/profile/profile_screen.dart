import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/motion/app_motion.dart';
import '../../app/router/router_names.dart';
import '../../app/theme/app_colors.dart';
import '../concerts/data/concert_demo_data.dart';
import '../concerts/data/demo_booking_store.dart';
import 'ticket_navigation.dart';
import 'data/local_profile_store.dart';
import 'data/local_collection_data.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _store = LocalProfileStore();
  late Future<Map<String, dynamic>> _profile;
  @override
  void initState() {
    super.initState();
    _profile = _store.load();
  }

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) {
      setState(() {
        _profile = _store.load();
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    body: SafeArea(
      child: FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          final profile = snapshot.data ?? LocalProfileStore.defaults;
          final name = profile['name'] as String? ?? 'Indie Listener';
          final username = profile['username'] as String? ?? '@listener';
          final genres =
              (profile['genres'] as List?)
                  ?.whereType<String>()
                  .where((genre) => genre.trim().isNotEmpty)
                  .toList() ??
              const <String>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('PROFIL', style: _eyebrow()),
                  IconButton(
                    tooltip: 'Edit profil',
                    onPressed: () => _open(RouteNames.profileEdit),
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
                        ClipOval(
                          child: Image.asset(
                            'assets/images/profile-avatar.png',
                            width: 68,
                            height: 68,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 14),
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
                                'AKUN LOKAL \u00B7 DATA DI PERANGKAT INI',
                                style: _eyebrow(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      profile['bio'] as String? ?? '',
                      style: _body(13, AppColors.homeSecondaryText),
                    ),
                    const SizedBox(height: 9),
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
                  ],
                ),
              ),
              FutureBuilder<List<Map<String, dynamic>>>(
                future: _store.loadJournalEntries(),
                builder: (context, state) {
                  final entries = state.data ?? const <Map<String, dynamic>>[];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: _sectionTitle('JURNAL TERBARU')),
                          TextButton(
                            onPressed: () => _open(RouteNames.musicJournal),
                            child: const Text('LIHAT SEMUA'),
                          ),
                        ],
                      ),
                      if (entries.isEmpty)
                        Text(
                          'Belum ada catatan jurnal.',
                          style: _body(12, AppColors.homeSecondaryText),
                        )
                      else
                        for (final entry in entries.take(2))
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(14),
                            decoration: _panel(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry['title'] as String? ?? '',
                                  style: _body(
                                    14,
                                    AppColors.homePrimaryText,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  entry['note'] as String? ?? '',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: _body(12, AppColors.homeSecondaryText),
                                ),
                              ],
                            ),
                          ),
                    ],
                  );
                },
              ),
              FutureBuilder<List<String>>(
                future: _store.loadFollowedArtistNames(),
                builder: (context, state) {
                  final artists = state.data ?? const <String>[];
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
                          children: artists
                              .map(
                                (name) => Chip(
                                  avatar: const Icon(
                                    Icons.person_outline,
                                    size: 16,
                                    color: AppColors.homeAccent,
                                  ),
                                  label: Text(name),
                                  backgroundColor: AppColors.homeSurface,
                                  side: const BorderSide(
                                    color: AppColors.homeBorder,
                                  ),
                                  labelStyle: _body(
                                    12,
                                    AppColors.homePrimaryText,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                    ],
                  );
                },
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
              _sectionTitle('JURNAL MUSIK'),
              const SizedBox(height: 9),
              _MenuTile(
                icon: Icons.menu_book_outlined,
                title: 'Catatan dengar & ulasan',
                subtitle: 'Buat jurnal musik pribadi di perangkat ini',
                onTap: () => _open(RouteNames.musicJournal),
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
              const SizedBox(height: 22),
              _sectionTitle('AKUN & PREFERENSI'),
              const SizedBox(height: 9),
              _MenuTile(
                icon: Icons.confirmation_number_outlined,
                title: 'Tiket saya',
                subtitle: 'Lihat rincian pesanan dan tiket',
                onTap: () => openMyTickets(context),
              ),
              const SizedBox(height: 8),
              _MenuTile(
                icon: Icons.person_outline_rounded,
                title: 'Edit profil',
                subtitle: 'Nama, nama pengguna, dan bio',
                onTap: () => _open(RouteNames.profileEdit),
              ),
              const SizedBox(height: 8),
              _MenuTile(
                icon: Icons.tune_rounded,
                title: 'Preferensi musik',
                subtitle: 'Atur genre yang kamu sukai',
                onTap: () => _open(RouteNames.musicPreferences),
              ),
            ],
          );
        },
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
  final _formKey = GlobalKey<FormState>();
  final _store = LocalProfileStore();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _location = TextEditingController();
  Map<String, dynamic> _profile = {};
  bool _loading = true;
  bool _saving = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final value = await _store.load();
    if (!mounted) return;
    _profile = value;
    _name.text = value['name'] as String;
    _username.text = value['username'] as String;
    _bio.text = value['bio'] as String;
    _location.text = value['location'] as String? ?? '';
    setState(() => _loading = false);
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
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    _profile['name'] = _name.text.trim();
    _profile['username'] = _username.text.trim().startsWith('@')
        ? _username.text.trim()
        : '@${_username.text.trim()}';
    _profile['bio'] = _bio.text.trim();
    _profile['location'] = _location.text.trim();
    try {
      await _store.save(_profile);
      if (!mounted) return;
      _showProfileToast(context, 'Profil tersimpan di perangkat ini.');
      context.pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      _showProfileToast(
        context,
        'Profil belum berhasil disimpan. Coba lagi.',
        isError: true,
      );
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
          children: [
            const CircleAvatar(
              radius: 42,
              backgroundImage: AssetImage('assets/images/profile-avatar.png'),
            ),
            const SizedBox(height: 18),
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
                  value == null || value.trim().isEmpty || value.trim() == '@'
                  ? 'Nama pengguna wajib diisi.'
                  : null,
            ),
            const SizedBox(height: 12),
            _FormField(controller: _bio, label: 'Bio', maxLines: 3),
            const SizedBox(height: 12),
            _FormField(controller: _location, label: 'Lokasi'),
            const SizedBox(height: 12),
            Text(
              'Perubahan profil tersimpan di perangkat ini.',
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
    _bookings = DemoBookingStore().getBookings();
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
              if (_saved.isEmpty)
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
    this.maxLines = 1,
  });
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final int maxLines;
  @override
  Widget build(BuildContext context) => TextFormField(
    key: ValueKey('profile-field-$label'),
    controller: controller,
    validator: validator,
    maxLines: maxLines,
    style: _body(14, AppColors.homePrimaryText),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: _body(12, AppColors.homeSecondaryText),
      filled: true,
      fillColor: AppColors.homeSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.homeBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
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
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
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
  borderRadius: BorderRadius.circular(12),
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
TextStyle _eyebrow() =>
    _body(10, AppColors.homeAccent, weight: FontWeight.w700);
