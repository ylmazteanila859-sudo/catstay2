import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/geo.dart';
import '../models.dart';

/// Builds one combined list of in-app notifications for a user:
///  - personal ones (messages, reservation updates)       -> `notifications`
///  - admin announcements for their role                  -> `announcements`
///  - new rooms / new boarding houses (students only)     -> `roomAlerts`
class NotificationService {
  static final _db = FirebaseFirestore.instance;

  static DateTime _at(Map<String, dynamic> m) =>
      (m['createdAt'] is Timestamp) ? (m['createdAt'] as Timestamp).toDate() : DateTime.now();

  static Stream<List<AppNotification>> stream(AppUser u) {
    final ctrl = StreamController<List<AppNotification>>();
    final subs = <StreamSubscription>[];
    var mine = <AppNotification>[], ann = <AppNotification>[], rooms = <AppNotification>[];

    void emit() {
      final all = [...mine, ...ann, ...rooms]..sort((a, b) => b.at.compareTo(a.at));
      if (!ctrl.isClosed) ctrl.add(all);
    }

    ctrl.onListen = () {
      subs.add(_db
          .collection('notifications')
          .where('toUid', isEqualTo: u.uid)
          .snapshots()
          .listen((s) {
        mine = [
          for (final d in s.docs)
            AppNotification(
                key: 'n_${d.id}',
                type: d['type'] ?? 'message',
                title: d['title'] ?? '',
                body: d['body'] ?? '',
                at: _at(d.data()),
                listingId: d.data()['listingId'],
                convoId: d.data()['convoId'])
        ];
        emit();
      }, onError: (_) {}));

      subs.add(_db
          .collection('announcements')
          .orderBy('createdAt', descending: true)
          .limit(20)
          .snapshots()
          .listen((s) {
        final mineAudience = u.role == 'owner' ? 'owners' : 'students';
        ann = [
          for (final d in s.docs)
            if (d['audience'] == 'all' || d['audience'] == mineAudience)
              AppNotification(
                  key: 'a_${d.id}',
                  type: 'announcement',
                  title: d['title'] ?? '',
                  body: d['body'] ?? '',
                  at: _at(d.data()))
        ];
        emit();
      }, onError: (_) {}));

      if (u.role == 'student') {
        subs.add(_db
            .collection('roomAlerts')
            .orderBy('createdAt', descending: true)
            .limit(20)
            .snapshots()
            .listen((s) {
          rooms = [
            for (final d in s.docs)
              () {
                final m = d.data();
                final km = travelFor((m['lat'] ?? 0).toDouble(), (m['lng'] ?? 0).toDouble())
                    .straightKm
                    .toStringAsFixed(1);
                final isNew = m['type'] == 'new_listing';
                return AppNotification(
                    key: 'r_${d.id}',
                    type: m['type'] ?? 'rooms_available',
                    title: isNew
                        ? 'New boarding house near CatSU'
                        : 'A room is available again',
                    body:
                        '${m['listingName']} · ${m['rooms']} room(s) · ₱${(m['rent'] ?? 0).toStringAsFixed(0)}/mo · $km km from CatSU',
                    at: _at(m),
                    listingId: m['listingId']);
              }()
          ];
          emit();
        }, onError: (_) {}));
      }
    };
    ctrl.onCancel = () {
      for (final s in subs) {
        s.cancel();
      }
      subs.clear();
    };
    return ctrl.stream;
  }
}
