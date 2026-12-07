import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../models.dart';
import '../../services/data_service.dart';
import '../../services/notification_service.dart';
import '../student/listing_detail_screen.dart';
import 'chat_screens.dart';

/// Bell icon with an unread badge. Also pops up a small banner when something
/// new arrives while the app is open (there is no push notification).
class NotificationBell extends StatefulWidget {
  final AppUser user;
  final Color? color;
  const NotificationBell({super.key, required this.user, this.color});
  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  late final Stream<List<AppNotification>> _stream = NotificationService.stream(
    widget.user,
  ).asBroadcastStream();
  final _startedAt = DateTime.now();
  StreamSubscription<List<AppNotification>>? _sub;
  List<AppNotification> items = [];
  final _known = <String>{};
  bool _first = true;

  @override
  void initState() {
    super.initState();
    _sub = _stream.listen((list) {
      if (!mounted) return;
      if (!_first) {
        final fresh = list.where(
          (n) => !_known.contains(n.key) && n.at.isAfter(_startedAt),
        );
        if (fresh.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(fresh.first.title),
                action: SnackBarAction(label: 'View', onPressed: _open),
              ),
            );
        }
      }
      _first = false;
      _known.addAll(list.map((n) => n.key));
      setState(() => items = list);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _open() => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => NotificationsScreen(
        user: widget.user,
        stream: _stream,
        initial: items,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final seen = widget.user.lastSeen ?? DateTime.fromMillisecondsSinceEpoch(0);
    final unread = items.where((n) => n.at.isAfter(seen)).length;
    return IconButton(
      tooltip: 'Notifications',
      color: widget.color,
      onPressed: _open,
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class NotificationsScreen extends StatefulWidget {
  final AppUser user;
  final Stream<List<AppNotification>> stream;
  final List<AppNotification> initial;
  const NotificationsScreen({
    super.key,
    required this.user,
    required this.stream,
    required this.initial,
  });
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final DateTime _seenBefore =
      widget.user.lastSeen ?? DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    DataService.markNotificationsSeen(widget.user.uid); // clears the badge
  }

  IconData _icon(String t) => switch (t) {
    'message' => Icons.chat_bubble_outline,
    'reservation' => Icons.event_available_outlined,
    'listing_approved' => Icons.check_circle_outline,
    'rooms_available' => Icons.meeting_room_outlined,
    'new_listing' => Icons.add_home_work_outlined,
    _ => Icons.campaign_outlined,
  };

  Future<void> _tap(AppNotification n) async {
    final u = widget.user;
    if (n.convoId != null) {
      final c = await DataService.getConvo(n.convoId!);
      if (c != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(convo: c, myUid: u.uid),
          ),
        );
      }
    } else if (n.listingId != null && u.role == 'student') {
      final l = await DataService.getListing(n.listingId!);
      if (l != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ListingDetailScreen(listing: l, user: u),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notifications')),
    body: StreamBuilder<List<AppNotification>>(
      stream: widget.stream,
      initialData: widget.initial,
      builder: (context, s) {
        final list = s.data ?? [];
        if (list.isEmpty) return const Center(child: Text('Nothing new yet.'));
        return ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, _) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final n = list[i];
            final isNew = n.at.isAfter(_seenBefore);
            return ListTile(
              tileColor: isNew ? AppColors.unviewedTint : null,
              leading: CircleAvatar(
                backgroundColor: AppColors.purple,
                child: Icon(_icon(n.type), color: Colors.white, size: 20),
              ),
              title: Text(
                n.title,
                style: TextStyle(fontWeight: isNew ? FontWeight.w700 : null),
              ),
              subtitle: Text(
                '${n.body}\n${DateFormat('MMM d, h:mm a').format(n.at)}',
              ),
              isThreeLine: true,
              onTap: () => _tap(n),
            );
          },
        );
      },
    ),
  );
}
