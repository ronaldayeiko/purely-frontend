import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/screens/message_thread_screen.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:marketplace_app/widgets/initials_avatar.dart';
import 'package:provider/provider.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  bool _loaded = false;
  late Future<List<ChatConversation>> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _future = _load();
    }
  }

  Future<List<ChatConversation>> _load() =>
      context.read<AppState>().repo.conversations();

  Future<void> _reload() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  Future<void> _open(ChatConversation c) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            MessageThreadScreen(conversationId: c.id, title: c.otherName),
      ),
    );
    if (mounted) {
      setState(() {
        _future = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
          children: [
            Text(
              'Chats',
              style: TextStyle(
                color: p.text,
                fontSize: 34,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            FutureBuilder<List<ChatConversation>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final items = snap.data ?? const <ChatConversation>[];
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Column(
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 48,
                          color: p.muted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No chats yet',
                          style: TextStyle(
                            color: p.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Message a seller from any listing to start a conversation.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: p.muted),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      _ChatRow(
                        convo: items[i],
                        tint: p.avatarTints[i % p.avatarTints.length],
                        showDivider: i < items.length - 1,
                        onTap: () => _open(items[i]),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({
    required this.convo,
    required this.tint,
    required this.showDivider,
    required this.onTap,
  });

  final ChatConversation convo;
  final Color tint;
  final bool showDivider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              children: [
                InitialsAvatar(
                  initials: initialsOf(convo.otherName),
                  size: 56,
                  color: tint,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              convo.otherName,
                              style: TextStyle(
                                color: p.text,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            shortDate(convo.lastAt),
                            style: TextStyle(color: p.muted, fontSize: 13),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        convo.lastMessage.isEmpty
                            ? convo.listingTitle
                            : convo.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.muted, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider) Divider(height: 3, thickness: 3, color: p.sep),
      ],
    );
  }
}
