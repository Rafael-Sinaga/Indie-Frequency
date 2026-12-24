import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_decorations.dart';
import '../../../shared/widgets/profile_avatar.dart';
import '../models/chat_message.dart';
import '../services/chat_service.dart';

class ChatRoomScreen extends StatefulWidget {
  const ChatRoomScreen({
    required this.conversationId,
    required this.peerName,
    required this.peerUsername,
    this.peerAvatarUrl,
    super.key,
  });

  final String conversationId;
  final String peerName;
  final String peerUsername;
  final String? peerAvatarUrl;

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final Stream<List<ChatMessage>> _messages = ChatService.instance
      .streamMessages(widget.conversationId);
  String? _lastMessageId;
  bool _sending = false;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final body = _messageController.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await ChatService.instance.sendMessage(widget.conversationId, body);
      _messageController.clear();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Pesan belum terkirim: $error')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToLatest(List<ChatMessage> messages) {
    if (messages.isEmpty || messages.last.id == _lastMessageId) return;
    _lastMessageId = messages.last.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.homeBackground,
    appBar: AppBar(
      backgroundColor: AppColors.homeBackground,
      foregroundColor: AppColors.homePrimaryText,
      titleSpacing: 0,
      title: Row(
        children: [
          ProfileAvatar(
            size: 38,
            displayName: widget.peerName,
            avatarUrl: widget.peerAvatarUrl,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.peerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.homePrimaryText,
                  ),
                ),
                Text(
                  widget.peerUsername,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 11,
                    color: AppColors.homeSecondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    body: Column(
      children: [
        Expanded(
          child: StreamBuilder<List<ChatMessage>>(
            stream: _messages,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Text(
                    'Chat belum dapat dimuat.',
                    style: GoogleFonts.spaceGrotesk(
                      color: AppColors.homeSecondaryText,
                    ),
                  ),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final messages = snapshot.data ?? const <ChatMessage>[];
              _scrollToLatest(messages);
              if (messages.isEmpty) {
                return Center(
                  child: Text(
                    'Mulai percakapan dengan ${widget.peerName}.',
                    style: GoogleFonts.spaceGrotesk(
                      color: AppColors.homeSecondaryText,
                    ),
                  ),
                );
              }
              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final message = messages[index];
                  final isMine =
                      message.senderId == ChatService.instance.currentUserId;
                  return _MessageBubble(message: message, isMine: isMine);
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: AppDecorations.glossySecondaryButton(
                      radius: 999,
                    ),
                    child: TextField(
                      controller: _messageController,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan...',
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox.square(
                  dimension: 48,
                  child: DecoratedBox(
                    decoration: AppDecorations.metallicButton(),
                    child: IconButton(
                      tooltip: 'Kirim pesan',
                      onPressed: _sending ? null : _sendMessage,
                      color: Colors.white,
                      icon: _sending
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded),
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

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final time = message.createdAt.toLocal();
    final timestamp =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * .78,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: isMine
                ? AppDecorations.metallicButton(radius: 18)
                : AppDecorations.glossyCard(radius: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    message.body,
                    style: GoogleFonts.spaceGrotesk(
                      fontSize: 13,
                      height: 1.4,
                      color: isMine ? Colors.white : AppColors.homePrimaryText,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  timestamp,
                  style: GoogleFonts.spaceGrotesk(
                    fontSize: 9,
                    color: isMine
                        ? Colors.white.withValues(alpha: .75)
                        : AppColors.homeSecondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
