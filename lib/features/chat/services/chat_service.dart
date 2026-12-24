import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_service.dart';
import '../models/chat_message.dart';

class ChatService {
  ChatService._();

  static final instance = ChatService._();

  String? get currentUserId => SupabaseService.currentUser?.id;

  SupabaseClient get _client {
    final client = SupabaseService.client;
    if (client == null) {
      throw StateError('Supabase belum tersedia untuk chat.');
    }
    return client;
  }

  Future<String> getOrCreateDm(String targetUserId) async {
    final result = await _client.rpc(
      'get_or_create_dm',
      params: {'target_user_id': targetUserId},
    );
    if (result is String && result.isNotEmpty) return result;
    if (result is Map && result['id'] != null) return result['id'].toString();
    if (result is List && result.isNotEmpty) {
      final first = result.first;
      if (first is String && first.isNotEmpty) return first;
      if (first is Map && first['id'] != null) return first['id'].toString();
    }
    throw StateError('RPC get_or_create_dm tidak mengembalikan ID percakapan.');
  }

  Stream<List<ChatMessage>> streamMessages(String conversationId) => _client
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('conversation_id', conversationId)
      .order('created_at')
      .map(
        (rows) => rows
            .map((row) => ChatMessage.fromJson(Map<String, dynamic>.from(row)))
            .toList(growable: false),
      );

  Future<void> sendMessage(String conversationId, String body) async {
    final client = _client;
    final user = client.auth.currentUser;
    final text = body.trim();
    if (user == null) throw StateError('Masuk untuk mengirim pesan.');
    if (text.isEmpty) return;

    await client.from('messages').insert({
      'conversation_id': conversationId,
      'sender_id': user.id,
      'body': text,
    });
    await client
        .from('conversations')
        .update({'updated_at': DateTime.now().toUtc().toIso8601String()})
        .eq('id', conversationId);
  }
}
