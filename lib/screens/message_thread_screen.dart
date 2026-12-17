import 'package:flutter/material.dart';
import 'package:marketplace_app/models/models.dart';
import 'package:marketplace_app/state/app_state.dart';
import 'package:marketplace_app/theme/palette.dart';
import 'package:provider/provider.dart';

class MessageThreadScreen extends StatefulWidget {
  const MessageThreadScreen({
    super.key,
    required this.conversationId,
    required this.title,
  });

  final String conversationId;
  final String title;

  @override
  State<MessageThreadScreen> createState() => _MessageThreadScreenState();
}

class _MessageThreadScreenState extends State<MessageThreadScreen> {
  final _text = TextEditingController();
  bool _loaded = false;
  late Stream<List<ChatMessage>> _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _stream = context.read<AppState>().repo.messages(widget.conversationId);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final t = _text.text.trim();
    if (t.isEmpty) return;
    _text.clear();
    await context.read<AppState>().repo.sendMessage(widget.conversationId, t);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final myId = context.read<AppState>().user?.id;

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _stream,
              builder: (context, snap) {
                final msgs = snap.data ?? const <ChatMessage>[];
                if (msgs.isEmpty) {
                  return Center(
                    child: Text(
                      'Say hello to ${widget.title}',
                      style: TextStyle(color: p.muted),
                    ),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) {
                    final m = msgs[msgs.length - 1 - i];
                    final mine = m.senderId == myId;
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: m.offerAmount != null
                          ? _OfferBubble(message: m, mine: mine)
                          : Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              constraints: const BoxConstraints(maxWidth: 280),
                              decoration: BoxDecoration(
                                color: mine ? p.blue : p.card,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                m.text,
                                style: TextStyle(
                                  color: mine ? Colors.white : p.text,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Message'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfferBubble extends StatelessWidget {
  const _OfferBubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(14),
      constraints: const BoxConstraints(maxWidth: 260),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.blue, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            mine ? 'Your offer' : 'Offer received',
            style: TextStyle(color: p.muted, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            formatKsh(message.offerAmount!),
            style: TextStyle(
              color: p.text,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (message.offerNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              message.offerNote,
              style: TextStyle(color: p.text, fontSize: 15),
            ),
          ],
        ],
      ),
    );
  }
}
