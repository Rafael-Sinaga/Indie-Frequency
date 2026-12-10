import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_colors.dart';
import '../../app/router/router_names.dart';
import '../../core/auth/auth_gate.dart';
import 'data/local_collection_data.dart';

class CollectionDetailScreen extends StatefulWidget {
  const CollectionDetailScreen({required this.collectionId, super.key});
  final String collectionId;

  @override
  State<CollectionDetailScreen> createState() => _CollectionDetailScreenState();
}

class _CollectionDetailScreenState extends State<CollectionDetailScreen> {
  static const _key = 'saved_demo_collections';
  bool _saved = false;
  bool _loading = true;
  List<String> _artists = const [];

  LocalMusicCollection? get _collection {
    final index = int.tryParse(widget.collectionId);
    return index != null && index >= 0 && index < localMusicCollections.length
        ? localMusicCollections[index]
        : null;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final preferences = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _saved = (preferences.getStringList(_key) ?? []).contains(
        _collection?.name,
      );
      _artists =
          preferences.getStringList(
            'demo_artist_collection_${Uri.encodeComponent(_collection?.name ?? '')}',
          ) ??
          const [];
      _loading = false;
    });
  }

  Future<void> _toggle() async {
    if (!requireAuthPrompt(context)) return;
    final name = _collection?.name;
    if (name == null) return;
    final preferences = await SharedPreferences.getInstance();
    final values = (preferences.getStringList(_key) ?? []).toSet();
    if (!values.add(name)) values.remove(name);
    await preferences.setStringList(_key, values.toList());
    if (mounted) setState(() => _saved = values.contains(name));
  }

  @override
  Widget build(BuildContext context) {
    final collection = _collection;
    if (collection == null) {
      return Scaffold(
        backgroundColor: AppColors.homeBackground,
        appBar: AppBar(backgroundColor: AppColors.homeBackground),
        body: const Center(child: Text('Koleksi tidak ditemukan.')),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.homeBackground,
      appBar: AppBar(
        title: const Text(
          'DETAIL KOLEKSI',
          style: TextStyle(color: AppColors.homePrimaryText, fontSize: 15),
        ),
        backgroundColor: AppColors.homeBackground,
        iconTheme: const IconThemeData(color: AppColors.homePrimaryText),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.homeAccent),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
              children: [
                Container(
                  height: 132,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.elevated,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ARSIP MUSIK  /  KOLEKSI PUBLIK',
                        style: TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: .7,
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Text(
                              collection.name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.primaryText,
                                fontSize: 24,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '#${collection.id.padLeft(2, '0')}',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${collection.owner} · ${collection.genre}',
                  style: const TextStyle(color: AppColors.homeSecondaryText),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _toggle,
                  icon: Icon(
                    _saved ? Icons.bookmark : Icons.bookmark_add_outlined,
                  ),
                  label: Text(
                    _saved ? 'TERSIMPAN DI PROFIL' : 'SIMPAN KE PROFIL',
                  ),
                ),
                const SizedBox(height: 24),
                if (_artists.isNotEmpty) ...[
                  const Text(
                    'ARTIS TERSIMPAN',
                    style: TextStyle(
                      color: AppColors.homePrimaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final artist in _artists)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.person_outline,
                        color: AppColors.homeAccent,
                      ),
                      title: Text(
                        artist,
                        style: const TextStyle(
                          color: AppColors.homePrimaryText,
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                ],
                const Text(
                  'PILIHAN MUSIK',
                  style: TextStyle(
                    color: AppColors.homePrimaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                for (var index = 0; index < collection.items.length; index++)
                  ListTile(
                    leading: Text(
                      (index + 1).toString().padLeft(2, '0'),
                      style: const TextStyle(color: AppColors.homeAccent),
                    ),
                    title: Text(
                      collection.items[index],
                      style: const TextStyle(color: AppColors.homePrimaryText),
                    ),
                    subtitle: const Text(
                      'Track pilihan',
                      style: TextStyle(color: AppColors.homeSecondaryText),
                    ),
                  ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => context.go(RouteNames.discover),
                  child: const Text('JELAJAHI MUSIK LAIN'),
                ),
              ],
            ),
    );
  }
}
