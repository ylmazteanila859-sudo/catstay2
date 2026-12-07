import 'package:cloud_firestore/cloud_firestore.dart';

const imageSections = {
  'exterior': 'Whole view',
  'rooms': 'Rooms',
  'facilities': 'Facilities',
  'rules': 'House rules',
};
const roomTypeOptions = ['Solo', 'Shared', 'Bedspace', 'Home-like'];
const genderLabels = {
  'both': 'Male & Female',
  'female': 'Female only',
  'male': 'Male only',
};
const utilityKeys = {
  'water': 'Water',
  'electricity': 'Electricity',
  'wifi': 'Wi-Fi',
};

DateTime? _ts(dynamic v) => v is Timestamp ? v.toDate() : null;
double _num(dynamic v) => (v ?? 0).toDouble();

class AppUser {
  final String uid, name, email, role, status; // role: student | owner | admin
  final bool approved; // owners need admin approval
  final DateTime? suspendedUntil,
      lastSeen; // lastSeen = last time notifications were opened
  AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.status = 'active', // active | suspended | banned
    this.approved = false,
    this.suspendedUntil,
    this.lastSeen,
  });

  factory AppUser.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return AppUser(
      uid: d.id,
      name: m['name'] ?? '',
      email: m['email'] ?? '',
      role: m['role'] ?? 'student',
      status: m['status'] ?? 'active',
      approved: m['approved'] ?? false,
      suspendedUntil: _ts(m['suspendedUntil']),
      lastSeen: _ts(m['lastSeenNotifications']),
    );
  }

  bool get isBlocked {
    if (status == 'banned') return true;
    if (status == 'suspended') {
      return suspendedUntil == null || suspendedUntil!.isAfter(DateTime.now());
    }
    return false;
  }
}

class Utility {
  bool available, included; // included = already part of the monthly rent
  double fee; // separate monthly payment when not included
  Utility({this.available = false, this.included = false, this.fee = 0});
  factory Utility.from(Map? m) => Utility(
    available: m?['available'] ?? false,
    included: m?['included'] ?? false,
    fee: _num(m?['fee']),
  );
  Map<String, dynamic> toMap() => {
    'available': available,
    'included': included,
    'fee': fee,
  };
  String get label => !available
      ? 'Not available'
      : included
      ? 'Included in rent'
      : 'Separate: ₱${fee.toStringAsFixed(0)}/month';
}

class Listing {
  String id,
      ownerId,
      ownerName,
      name,
      description,
      address,
      gender,
      houseRules,
      curfew,
      status;
  double lat, lng, monthlyRent, deposit, otherFees;
  int availableRooms;
  final bool isPrototype;
  List<String> roomTypes;
  Map<String, List<String>> images;
  Map<String, Utility> utilities;
  DateTime? priceUpdatedAt;

  Listing({
    this.id = '',
    this.ownerId = '',
    this.ownerName = '',
    this.name = '',
    this.description = '',
    this.address = '',
    this.gender = 'both',
    this.houseRules = '',
    this.curfew = '',
    this.status = 'pending', // pending | approved | hidden
    this.lat = 0,
    this.lng = 0,
    this.monthlyRent = 0,
    this.deposit = 0,
    this.otherFees = 0,
    this.availableRooms = 1,
    this.isPrototype = false,
    List<String>? roomTypes,
    Map<String, List<String>>? images,
    Map<String, Utility>? utilities,
    this.priceUpdatedAt,
  }) : roomTypes = roomTypes ?? [],
       images = images ?? {for (final k in imageSections.keys) k: <String>[]},
       utilities =
           utilities ?? {for (final k in utilityKeys.keys) k: Utility()};

  factory Listing.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    final rawImgs = (m['images'] as Map?) ?? {};
    final rawU = (m['utilities'] as Map?) ?? {};
    return Listing(
      id: d.id,
      ownerId: m['ownerId'] ?? '',
      ownerName: m['ownerName'] ?? '',
      name: m['name'] ?? '',
      description: m['description'] ?? '',
      address: m['address'] ?? '',
      gender: m['gender'] ?? 'both',
      houseRules: m['houseRules'] ?? '',
      curfew: m['curfew'] ?? '',
      status: m['status'] ?? 'pending',
      lat: _num(m['lat']),
      lng: _num(m['lng']),
      monthlyRent: _num(m['monthlyRent']),
      deposit: _num(m['deposit']),
      otherFees: _num(m['otherFees']),
      availableRooms: (m['availableRooms'] ?? 0) as int,
      roomTypes: List<String>.from(m['roomTypes'] ?? const []),
      images: {
        for (final k in imageSections.keys)
          k: List<String>.from(rawImgs[k] ?? const []),
      },
      utilities: {
        for (final k in utilityKeys.keys) k: Utility.from(rawU[k] as Map?),
      },
      priceUpdatedAt: _ts(m['priceUpdatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'ownerId': ownerId,
    'ownerName': ownerName,
    'name': name,
    'description': description,
    'address': address,
    'gender': gender,
    'houseRules': houseRules,
    'curfew': curfew,
    'status': status,
    'lat': lat,
    'lng': lng,
    'monthlyRent': monthlyRent,
    'deposit': deposit,
    'otherFees': otherFees,
    'availableRooms': availableRooms,
    'roomTypes': roomTypes,
    'images': images,
    'utilities': {for (final e in utilities.entries) e.key: e.value.toMap()},
  };

  String? get cover {
    for (final k in imageSections.keys) {
      if (images[k]!.isNotEmpty) return images[k]!.first;
    }
    return null;
  }

  List<String> get allImages => [
    for (final k in imageSections.keys) ...images[k]!,
  ];
}

class PricePoint {
  final double rent, deposit, otherFees;
  final DateTime? at;
  PricePoint(this.rent, this.deposit, this.otherFees, this.at);
  factory PricePoint.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return PricePoint(
      _num(m['monthlyRent']),
      _num(m['deposit']),
      _num(m['otherFees']),
      _ts(m['at']),
    );
  }
}

class Reservation {
  final String id, listingId, listingName, studentId, studentName, ownerId;
  final String status; // pending | confirmed | declined | cancelled | completed
  final DateTime? moveIn, createdAt;
  Reservation({
    required this.id,
    required this.listingId,
    required this.listingName,
    required this.studentId,
    required this.studentName,
    required this.ownerId,
    required this.status,
    this.moveIn,
    this.createdAt,
  });
  factory Reservation.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return Reservation(
      id: d.id,
      listingId: m['listingId'] ?? '',
      listingName: m['listingName'] ?? '',
      studentId: m['studentId'] ?? '',
      studentName: m['studentName'] ?? '',
      ownerId: m['ownerId'] ?? '',
      status: m['status'] ?? 'pending',
      moveIn: _ts(m['moveIn']),
      createdAt: _ts(m['createdAt']),
    );
  }
}

class OwnerRating {
  final String userId, userName, listingId, reservationId;
  final int rating;
  final DateTime? updatedAt;

  const OwnerRating({
    required this.userId,
    required this.userName,
    required this.listingId,
    required this.reservationId,
    required this.rating,
    this.updatedAt,
  });

  factory OwnerRating.fromMap(String id, Map<String, dynamic> map) =>
      OwnerRating(
        userId: id,
        userName: map['userName'] ?? '',
        listingId: map['listingId'] ?? '',
        reservationId: map['reservationId'] ?? '',
        rating: map['rating'] ?? 0,
        updatedAt: _ts(map['updatedAt']),
      );
}

class RoomComment {
  final String userId, userName, text;
  final DateTime? updatedAt;

  const RoomComment({
    required this.userId,
    required this.userName,
    required this.text,
    this.updatedAt,
  });

  factory RoomComment.fromMap(String id, Map<String, dynamic> map) =>
      RoomComment(
        userId: id,
        userName: map['userName'] ?? '',
        text: map['text'] ?? '',
        updatedAt: _ts(map['updatedAt']),
      );
}

class Convo {
  final String id,
      listingId,
      listingName,
      studentId,
      studentName,
      ownerId,
      ownerName;
  final String lastMessage;
  final DateTime? updatedAt;
  Convo({
    required this.id,
    required this.listingId,
    required this.listingName,
    required this.studentId,
    required this.studentName,
    required this.ownerId,
    required this.ownerName,
    this.lastMessage = '',
    this.updatedAt,
  });

  static String makeId(String listingId, String studentId) =>
      '${listingId}_$studentId';

  factory Convo.fromDoc(DocumentSnapshot d) {
    final m = d.data() as Map<String, dynamic>;
    return Convo(
      id: d.id,
      listingId: m['listingId'] ?? '',
      listingName: m['listingName'] ?? '',
      studentId: m['studentId'] ?? '',
      studentName: m['studentName'] ?? '',
      ownerId: m['ownerId'] ?? '',
      ownerName: m['ownerName'] ?? '',
      lastMessage: m['lastMessage'] ?? '',
      updatedAt: _ts(m['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'listingId': listingId,
    'listingName': listingName,
    'studentId': studentId,
    'studentName': studentName,
    'ownerId': ownerId,
    'ownerName': ownerName,
    'participants': [studentId, ownerId],
  };

  String otherName(String myUid) =>
      myUid == studentId ? ownerName : studentName;
}

/// One item in the in-app notification list.
class AppNotification {
  final String
  key,
  type,
  title,
  body; // message | reservation | listing_approved | room alert | announcement
  final DateTime at;
  final String? listingId, convoId;
  AppNotification({
    required this.key,
    required this.type,
    required this.title,
    required this.body,
    required this.at,
    this.listingId,
    this.convoId,
  });
}
