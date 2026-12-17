import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/theme/app_colors.dart';
import '../../shared/widgets/app_feedback_popup.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  static const _key = 'demo_music_journal';
  final _store = SharedPreferences.getInstance();
  List<Map<String, dynamic>> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final preferences = await _store;
      final raw = preferences.getString(_key);
      final decoded = raw == null ? <dynamic>[] : jsonDecode(raw) as List;
      if (!mounted) return;
      setState(() {
        _entries = decoded
            .whereType<Map>()
            .map((entry) => Map<String, dynamic>.from(entry))
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final preferences = await _store;
    await preferences.setString(_key, jsonEncode(_entries));
  }

  Future<void> _edit({Map<String, dynamic>? entry, int? index}) async {
    final result = await showDialog<(String, String, int)>(
      context: context,
      builder: (_) => _JournalEntryDialog(
        initialTitle: entry?['title'] as String? ?? '',
        initialNote: entry?['note'] as String? ?? '',
        initialRating: entry?['rating'] as int? ?? 3,
        isEditing: entry != null,
      ),
    );
    if (result == null || !mounted) return;
    final data = {'title': result.$1, 'note': result.$2, 'rating': result.$3};
    setState(() {
      if (index == null) {
        _entries.insert(0, data);
      } else {
        _entries[index] = data;
      }
    });
    await _save();
    if (mounted) {
      AppFeedbackPopup.success(
        context,
        title: 'Catatan Tersimpan',
        message: 'Catatan tersimpan di perangkat ini.',
        autoDismissAfter: const Duration(seconds: 2),
      );
    }
  }

  Future<void> _delete(int index) async {
    setState(() => _entries.removeAt(index));
    await _save();
    if (mounted) {
      AppFeedbackPopup.info(
        context,
        title: 'Catatan Dihapus',
        message: 'Catatan dihapus.',
        autoDismissAfter: const Duration(seconds: 2),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: AppBar(
      title: const Text(
        'JURNAL MUSIK',
        style: TextStyle(color: AppColors.homePrimaryText, fontSize: 15),
      ),
      backgroundColor: AppColors.homeBackground,
      iconTheme: const IconThemeData(color: AppColors.homePrimaryText),
      actions: [
        IconButton(
          key: const ValueKey('journal-add'),
          tooltip: 'Tambah catatan',
          onPressed: () => _edit(),
          icon: const Icon(Icons.add, color: AppColors.homeAccent),
        ),
      ],
    ),
    body: _loading
        ? const Center(
            child: CircularProgressIndicator(color: AppColors.homeAccent),
          )
        : _entries.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    size: 48,
                    color: AppColors.homeAccent,
                  ),
                  const SizedBox(height: 12),
                  const Text('Jurnalmu dimulai dari sini', style: _title),
                  const SizedBox(height: 6),
                  const Text(
                    'Catatan dan rating disimpan di perangkat ini.',
                    textAlign: TextAlign.center,
                    style: _body,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _edit(),
                    child: const Text('TULIS CATATAN'),
                  ),
                ],
              ),
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: _entries.length,
            itemBuilder: (context, index) {
              final entry = _entries[index];
              return Card(
                color: AppColors.homeSurface,
                child: ListTile(
                  title: Text(entry['title'] as String, style: _title),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      '${'★' * (entry['rating'] as int)}\n${entry['note']}',
                      style: _body,
                    ),
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) {
                      if (action == 'edit') _edit(entry: entry, index: index);
                      if (action == 'delete') _delete(index);
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'edit', child: Text('Edit')),
                      PopupMenuItem(value: 'delete', child: Text('Hapus')),
                    ],
                  ),
                ),
              );
            },
          ),
  );
}

const _title = TextStyle(
  color: AppColors.homePrimaryText,
  fontWeight: FontWeight.w700,
);
const _body = TextStyle(
  color: AppColors.homeSecondaryText,
  fontSize: 13,
  height: 1.45,
);

class _JournalEntryDialog extends StatefulWidget {
  const _JournalEntryDialog({
    required this.initialTitle,
    required this.initialNote,
    required this.initialRating,
    required this.isEditing,
  });

  final String initialTitle;
  final String initialNote;
  final int initialRating;
  final bool isEditing;

  @override
  State<_JournalEntryDialog> createState() => _JournalEntryDialogState();
}

class _JournalEntryDialogState extends State<_JournalEntryDialog> {
  late final _titleController = TextEditingController(
    text: widget.initialTitle,
  );
  late final _noteController = TextEditingController(text: widget.initialNote);
  late int _rating = widget.initialRating;
  bool _invalid = false;

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.homeSurface,
    title: Text(
      widget.isEditing ? 'Edit catatan' : 'Catatan baru',
      style: _title,
    ),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _titleController,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Album, artis, atau lagu',
          ),
        ),
        TextField(
          controller: _noteController,
          maxLines: 3,
          maxLength: 300,
          onChanged: (_) => setState(() => _invalid = false),
          decoration: const InputDecoration(labelText: 'Catatan / ulasan'),
        ),
        if (_invalid)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'Isi judul dan catatan sebelum menyimpan.',
              style: TextStyle(color: AppColors.error, fontSize: 12),
            ),
          ),
        DropdownButtonFormField<int>(
          initialValue: _rating,
          decoration: const InputDecoration(labelText: 'Rating'),
          items: [1, 2, 3, 4, 5]
              .map(
                (value) =>
                    DropdownMenuItem(value: value, child: Text('$value / 5')),
              )
              .toList(),
          onChanged: (value) => setState(() => _rating = value ?? _rating),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('BATAL'),
      ),
      FilledButton(
        onPressed: () {
          final title = _titleController.text.trim();
          final note = _noteController.text.trim();
          if (title.isEmpty || note.isEmpty) {
            setState(() => _invalid = true);
            return;
          }
          Navigator.pop(context, (title, note, _rating));
        },
        child: const Text('SIMPAN'),
      ),
    ],
  );
}
