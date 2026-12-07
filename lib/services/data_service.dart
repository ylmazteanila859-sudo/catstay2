import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/prototype_listings.dart';
import '../models.dart';

class DataService {
  static final _db = FirebaseFirestore.instance;

  // ---------- Listings ----------
  static Stream<List<Listing>> approvedListings() async* {
    final prototypes = buildPrototypeListings();
    yield prototypes;

    await for (final snapshot in _db
        .collection('listings')
        .where('status', isEqualTo: 'approved')
        .snapshots()) {
      final listings = {for (final l in prototypes) l.id: l};
      for (final doc in snapshot.docs) {
        final listing = Listing.fromDoc(doc);
        listings[listing.id] = listing;
      }
      yield listings.values.toList();
    }
  }

  static Stream<List<Listing>> ownerListings(String uid) => _db
      .collection('listings')
      .where('ownerId', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(Listing.fromDoc).toList());

  static Stream<List<Listing>> allListings() => _db
      .collection('listings')
      .snapshots()
      .map((s) => s.docs.map(Listing.fromDoc).toList());

  /// New listings are published immediately, with owner and student notifications.
  static Future<void> saveListing(
    Listing l, {
    required bool isNew,
    required bool priceChanged,
  }) async {
    final ref = _db.collection('listings').doc(l.id);
    final data = l.toMap();
    if (isNew) data['status'] = 'approved';
    if (priceChanged) data['priceUpdatedAt'] = FieldValue.serverTimestamp();

    final batch = _db.batch()..set(ref, data, SetOptions(merge: true));
    if (isNew) {
      batch.set(_db.collection('notifications').doc(), {
        'toUid': l.ownerId,
        'fromUid': l.ownerId,
        'type': 'listing_approved',
        'title': 'Boarding house listing approved',
        'body': '${l.name} is now live on CatStay.',
        'listingId': l.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
      batch.set(_db.collection('roomAlerts').doc(), {
        'type': 'new_listing',
        'listingId': l.id,
        'listingName': l.name,
        'ownerId': l.ownerId,
        'rooms': l.availableRooms,
        'rent': l.monthlyRent,
        'lat': l.lat,
        'lng': l.lng,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    if (priceChanged) {
      batch.set(ref.collection('priceHistory').doc(), {
        'monthlyRent': l.monthlyRent,
        'deposit': l.deposit,
        'otherFees': l.otherFees,
        'at': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// +1 / -1 room. When a full house gets a room back, students get a "room available" alert.
  static Future<void> adjustRooms(Listing l, int delta) async {
    await _db.collection('listings').doc(l.id).update({
      'availableRooms': FieldValue.increment(delta),
    });
    if (l.availableRooms == 0 && delta > 0 && l.status == 'approved') {
      await postRoomAlert(l, 'rooms_available', l.availableRooms + delta);
    }
  }

  /// Public alert feed read by all students (rooms_available | new_listing).
  static Future<void> postRoomAlert(Listing l, String type, int rooms) async {
    try {
      await _db.collection('roomAlerts').add({
        'type': type,
        'listingId': l.id,
        'listingName': l.name,
        'ownerId': l.ownerId,
        'rooms': rooms,
        'rent': l.monthlyRent,
        'lat': l.lat,
        'lng': l.lng,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  static Future<Listing?> getListing(String id) async {
    final d = await _db.collection('listings').doc(id).get();
    return d.exists ? Listing.fromDoc(d) : null;
  }

  static Future<Convo?> getConvo(String id) async {
    final d = await _db.collection('conversations').doc(id).get();
    return d.exists ? Convo.fromDoc(d) : null;
  }

  // ---------- In-app notifications ----------
  static Future<void> _notify({
    required String toUid,
    required String from,
    required String type,
    required String title,
    required String body,
    Map<String, dynamic> extra = const {},
  }) async {
    await _db.collection('notifications').add({
      'toUid': toUid,
      'fromUid': from,
      'type': type,
      'title': title,
      'body': body,
      ...extra,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  static Future<void> markNotificationsSeen(String uid) => _db
      .collection('users')
      .doc(uid)
      .update({'lastSeenNotifications': FieldValue.serverTimestamp()});

  static Future<void> deleteListing(String id) =>
      _db.collection('listings').doc(id).delete();

  static Stream<List<PricePoint>> priceHistory(String listingId) => _db
      .collection('listings')
      .doc(listingId)
      .collection('priceHistory')
      .orderBy('at', descending: true)
      .snapshots()
      .map((s) => s.docs.map(PricePoint.fromDoc).toList());

  // ---------- Viewed marks (per student) ----------
  static Stream<Set<String>> viewedIds(String? uid) {
    if (uid == null) return Stream.value(<String>{});
    return _db
        .collection('users')
        .doc(uid)
        .collection('viewed')
        .snapshots()
        .map((s) => s.docs.map((d) => d.id).toSet());
  }

  static Future<void> markViewed(String uid, String listingId) => _db
      .collection('users')
      .doc(uid)
      .collection('viewed')
      .doc(listingId)
      .set({'at': FieldValue.serverTimestamp()});

  // ---------- Favorites ----------
  static Stream<Set<String>> favoriteIds(String? uid) {
    if (uid == null) return Stream.value(<String>{});
    return _db
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .snapshots()
        .map((s) => s.docs.map((d) => d.id).toSet());
  }

  static Future<void> setFavorite(
    String uid,
    Listing listing,
    bool favorite,
  ) async {
    final ref = _db
        .collection('users')
        .doc(uid)
        .collection('favorites')
        .doc(listing.id);
    if (favorite) {
      await ref.set({
        'listingId': listing.id,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.delete();
    }
  }

  // ---------- Owner ratings ----------
  static Stream<List<OwnerRating>> ownerRatings(String ownerId) => _db
      .collection('ownerRatings')
      .doc(ownerId)
      .collection('ratings')
      .snapshots()
      .map((s) {
        final ratings = s.docs
            .map((d) => OwnerRating.fromMap(d.id, d.data()))
            .toList();
        ratings.sort(
          (a, b) => (b.updatedAt ?? DateTime(0)).compareTo(
            a.updatedAt ?? DateTime(0),
          ),
        );
        return ratings;
      });

  static Stream<DocumentSnapshot<Map<String, dynamic>>> ownerRatingByStudent(
    String ownerId,
    String studentId,
  ) => _db
      .collection('ownerRatings')
      .doc(ownerId)
      .collection('ratings')
      .doc(studentId)
      .snapshots();

  static Future<void> saveOwnerRating({
    required AppUser student,
    required String ownerId,
    required String listingId,
    required String reservationId,
    required int rating,
  }) => _db
      .collection('ownerRatings')
      .doc(ownerId)
      .collection('ratings')
      .doc(student.uid)
      .set({
        'userId': student.uid,
        'userName': student.name,
        'listingId': listingId,
        'reservationId': reservationId,
        'rating': rating,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  // ---------- Room comments ----------
  static Stream<List<RoomComment>> roomComments(String listingId) => _db
      .collection('listings')
      .doc(listingId)
      .collection('comments')
      .snapshots()
      .map((s) {
        final comments = s.docs
            .map((d) => RoomComment.fromMap(d.id, d.data()))
            .toList();
        comments.sort(
          (a, b) => (b.updatedAt ?? DateTime(0)).compareTo(
            a.updatedAt ?? DateTime(0),
          ),
        );
        return comments;
      });

  static Stream<DocumentSnapshot<Map<String, dynamic>>> roomCommentByStudent(
    String listingId,
    String studentId,
  ) => _db
      .collection('listings')
      .doc(listingId)
      .collection('comments')
      .doc(studentId)
      .snapshots();

  static Future<void> saveRoomComment({
    required AppUser student,
    required String listingId,
    required String text,
  }) => _db
      .collection('listings')
      .doc(listingId)
      .collection('comments')
      .doc(student.uid)
      .set({
        'userId': student.uid,
        'userName': student.name,
        'text': text.trim(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

  static Future<void> deleteRoomComment(String listingId, String studentId) =>
      _db
          .collection('listings')
          .doc(listingId)
          .collection('comments')
          .doc(studentId)
          .delete();

  static Future<void> reportRoomComment({
    required AppUser reporter,
    required String listingId,
    required RoomComment comment,
  }) => _db.collection('reports').add({
    'type': 'room_comment',
    'listingId': listingId,
    'commenterId': comment.userId,
    'commenterName': comment.userName,
    'reportedBy': reporter.uid,
    'reason': 'inappropriate_comment',
    'createdAt': FieldValue.serverTimestamp(),
  });

  // ---------- Reservations ----------
  static Future<void> requestReservation(
    Listing l,
    AppUser student,
    DateTime moveIn,
  ) async {
    await _db.collection('reservations').add({
      'listingId': l.id,
      'listingName': l.name,
      'ownerId': l.ownerId,
      'studentId': student.uid,
      'studentName': student.name,
      'moveIn': Timestamp.fromDate(moveIn),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    await _notify(
      toUid: l.ownerId,
      from: student.uid,
      type: 'reservation',
      title: 'New reservation request',
      body: '${student.name} wants to move in to ${l.name}.',
      extra: {'listingId': l.id},
    );
  }

  static Stream<List<Reservation>> reservations(
    String uid, {
    required bool asOwner,
  }) {
    return _db
        .collection('reservations')
        .where(asOwner ? 'ownerId' : 'studentId', isEqualTo: uid)
        .snapshots()
        .map((s) {
          final list = s.docs.map(Reservation.fromDoc).toList();
          list.sort(
            (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
              a.createdAt ?? DateTime.now(),
            ),
          );
          return list;
        });
  }

  static Future<void> setReservationStatus(Reservation r, String status) async {
    await _db.collection('reservations').doc(r.id).update({'status': status});
    if (status == 'cancelled') {
      await _notify(
        toUid: r.ownerId,
        from: r.studentId,
        type: 'reservation',
        title: 'Request cancelled',
        body: '${r.studentName} cancelled the request for ${r.listingName}.',
      );
    } else if (status == 'completed') {
      await _notify(
        toUid: r.ownerId,
        from: r.studentId,
        type: 'reservation',
        title: 'Stay completed',
        body:
            '${r.studentName} marked the stay at ${r.listingName} as completed.',
        extra: {'listingId': r.listingId},
      );
    } else {
      await _notify(
        toUid: r.studentId,
        from: r.ownerId,
        type: 'reservation',
        title: 'Reservation $status',
        body: 'Your request for ${r.listingName} was $status.',
        extra: {'listingId': r.listingId},
      );
    }
  }

  // ---------- Messaging (student <-> owner, in-app only) ----------
  static Stream<List<Convo>> conversations(String uid) => _db
      .collection('conversations')
      .where('participants', arrayContains: uid)
      .snapshots()
      .map((s) {
        final list = s.docs.map(Convo.fromDoc).toList();
        list.sort(
          (a, b) => (b.updatedAt ?? DateTime.now()).compareTo(
            a.updatedAt ?? DateTime.now(),
          ),
        );
        return list;
      });

  static Stream<List<Map<String, dynamic>>> messages(String convoId) => _db
      .collection('conversations')
      .doc(convoId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => d.data()).toList());

  static Future<void> sendMessage(Convo c, String senderId, String text) async {
    final ref = _db.collection('conversations').doc(c.id);
    final batch = _db.batch();
    batch.set(ref, {
      ...c.toMap(),
      'lastMessage': text,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.set(ref.collection('messages').doc(), {
      'senderId': senderId,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    final fromStudent = senderId == c.studentId;
    await _notify(
      toUid: fromStudent ? c.ownerId : c.studentId,
      from: senderId,
      type: 'message',
      title: fromStudent
          ? '${c.studentName} sent a message'
          : '${c.ownerName} replied',
      body: text,
      extra: {'convoId': c.id, 'listingId': c.listingId},
    );
  }

  // ---------- App settings (home banner image) ----------
  static Stream<String?> heroUrl() =>
      _db.collection('settings').doc('app').snapshots().map((d) {
        final u = (d.data()?['heroUrl'] as String?)?.trim();
        return (u == null || u.isEmpty) ? null : u;
      });

  static Future<void> setHeroUrl(String adminUid, String url) async {
    await _db.collection('settings').doc('app').set({
      'heroUrl': url.trim(),
    }, SetOptions(merge: true));
    await audit(adminUid, 'hero_image', url.trim());
  }

  // ---------- Admin ----------
  static Stream<List<AppUser>> allUsers() => _db
      .collection('users')
      .snapshots()
      .map((s) => s.docs.map(AppUser.fromDoc).toList());

  static Future<void> audit(String adminUid, String action, String target) =>
      _db.collection('auditLogs').add({
        'admin': adminUid,
        'action': action,
        'target': target,
        'at': FieldValue.serverTimestamp(),
      });

  static Future<void> updateUser(
    String adminUid,
    String uid,
    Map<String, dynamic> patch,
    String action,
  ) async {
    await _db.collection('users').doc(uid).update(patch);
    await audit(adminUid, action, 'user:$uid');
  }

  static Future<void> setListingStatus(
    String adminUid,
    Listing l,
    String status,
  ) async {
    await _db.collection('listings').doc(l.id).update({'status': status});
    await audit(adminUid, 'listing_$status', 'listing:${l.id}');
    if (status == 'approved' && l.status == 'pending') {
      await postRoomAlert(
        l,
        'new_listing',
        l.availableRooms,
      ); // "new boarding house near CatSU"
      await _notify(
        toUid: l.ownerId,
        from: adminUid,
        type: 'listing_approved',
        title: 'Boarding house listing approved',
        body: '${l.name} is now live on CatStay.',
        extra: {'listingId': l.id},
      );
    }
  }

  static Future<void> postAnnouncement(
    String adminUid,
    String title,
    String body,
    String audience,
  ) async {
    await _db.collection('announcements').add({
      'title': title,
      'body': body,
      'audience': audience, // all | students | owners
      'createdAt': FieldValue.serverTimestamp(),
    });
    await audit(adminUid, 'announcement', title);
  }

  static Stream<QuerySnapshot<Map<String, dynamic>>> announcements() => _db
      .collection('announcements')
      .orderBy('createdAt', descending: true)
      .snapshots();

  static Future<int> count(
    String collection, {
    String? field,
    Object? equals,
  }) async {
    Query<Map<String, dynamic>> q = _db.collection(collection);
    if (field != null) q = q.where(field, isEqualTo: equals);
    return (await q.count().get()).count ?? 0;
  }
}
