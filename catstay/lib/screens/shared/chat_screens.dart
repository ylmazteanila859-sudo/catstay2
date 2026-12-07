import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../models.dart';
import '../../services/data_service.dart';

/// List of conversations (works for students and owners).
class MessagesScreen extends StatelessWidget {
  final AppUser user;
  const MessagesScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: StreamBuilder<List<Convo>>(
          stream: DataService.conversations(user.uid),
          builder: (context, s) {
            final list = s.data ?? [];
            if (list.isEmpty) return const Center(child: Text('No messages yet.'));
            return ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final c = list[i];
                return ListTile(
                  leading: const CircleAvatar(
                      backgroundColor: AppColors.purple,
                      child: Icon(Icons.person, color: Colors.white)),
                  title: Text(c.otherName(user.uid)),
                  subtitle: Text('${c.listingName} · ${c.lastMessage}',
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => ChatScreen(convo: c, myUid: user.uid))),
                );
              },
            );
          },
        ),
      );
}

class ChatScreen extends StatefulWidget {
  final Convo convo;
  final String myUid;
  const ChatScreen({super.key, required this.convo, required this.myUid});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ctrl = TextEditingController();

  Future<void> _send() async {
    final text = ctrl.text.trim();
    if (text.isEmpty) return;
    ctrl.clear();
    await DataService.sendMessage(widget.convo, widget.myUid, text);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.convo;
    return Scaffold(
      appBar: AppBar(
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(c.otherName(widget.myUid)),
        Text(c.listingName, style: const TextStyle(fontSize: 12)),
      ])),
      body: Column(children: [
        Expanded(
          child: StreamBuilder<List<Map<String, dynamic>>>(
            stream: DataService.messages(c.id),
            builder: (context, s) {
              // A brand-new conversation has no messages (and may not be readable yet).
              final msgs = s.hasError ? <Map<String, dynamic>>[] : (s.data ?? []);
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(12),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final mine = msgs[i]['senderId'] == widget.myUid;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: const BoxConstraints(maxWidth: 480),
                      decoration: BoxDecoration(
                          color: mine ? AppColors.purple : Colors.white,
                          borderRadius: BorderRadius.circular(18)),
                      child: Text(msgs[i]['text'] ?? '',
                          style: TextStyle(color: mine ? Colors.white : AppColors.deep)),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(children: [
              Expanded(
                  child: TextField(
                      controller: ctrl,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(hintText: 'Type a message'))),
              const SizedBox(width: 8),
              IconButton.filled(onPressed: _send, icon: const Icon(Icons.send)),
            ]),
          ),
        ),
      ]),
    );
  }
}
