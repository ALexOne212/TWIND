/// TWIND data models. Plain Dart objects with JSON serialization so every
/// entity can be persisted in SQLite as a document and synced with Supabase later.
library;

double _d(dynamic v, [double fallback = 0]) =>
    v == null ? fallback : (v as num).toDouble();
int _i(dynamic v, [int fallback = 0]) =>
    v == null ? fallback : (v as num).toInt();
bool _b(dynamic v, [bool fallback = false]) => v == null ? fallback : v as bool;
String _s(dynamic v, [String fallback = '']) =>
    v == null ? fallback : v as String;
DateTime _dt(dynamic v, [DateTime? fallback]) =>
    v == null ? (fallback ?? DateTime.now()) : DateTime.parse(v as String);
String _iso(DateTime d) => d.toIso8601String();
List<String> _strList(dynamic v) =>
    (v as List? ?? const []).map((e) => e.toString()).toList();
List<GeoPoint> _geoList(dynamic v) => (v as List? ?? const [])
    .map((e) => GeoPoint.fromJson(Map<String, dynamic>.from(e as Map)))
    .toList();

bool _listEq(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class GeoPoint {
  final double lat;
  final double lng;
  const GeoPoint(this.lat, this.lng);

  factory GeoPoint.fromJson(Map<String, dynamic> j) =>
      GeoPoint(_d(j['lat']), _d(j['lng']));
  Map<String, dynamic> toJson() => {'lat': lat, 'lng': lng};

  @override
  bool operator ==(Object other) =>
      other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

class Rider {
  Rider({
    required this.id,
    required this.name,
    required this.username,
    this.bio = '',
    this.city = '',
    this.bike = '',
    this.xp = 0,
    this.followers = 0,
    this.following = 0,
    this.isFollowing = false,
    this.isFriend = false,
    this.online = false,
    this.isMe = false,
    this.hue = 210,
    this.pos = const GeoPoint(55.751244, 37.618423),
    this.coverAsset = 'assets/photos/cover_05.jpg',
    this.tags = const [],
  });

  String id;
  String name;
  String username;
  String bio;
  String city;
  String bike;
  int xp;
  int followers;
  int following;
  bool isFollowing;
  bool isFriend;
  bool online;
  bool isMe;
  double hue;
  GeoPoint pos;
  String coverAsset;
  List<String> tags;

  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'R';
    if (parts.length == 1) return parts.first.characters1;
    return '${parts[0].characters1}${parts[1].characters1}';
  }

  factory Rider.fromJson(Map<String, dynamic> j) => Rider(
    id: _s(j['id']),
    name: _s(j['name']),
    username: _s(j['username']),
    bio: _s(j['bio']),
    city: _s(j['city']),
    bike: _s(j['bike']),
    xp: _i(j['xp']),
    followers: _i(j['followers']),
    following: _i(j['following']),
    isFollowing: _b(j['isFollowing']),
    isFriend: _b(j['isFriend']),
    online: _b(j['online']),
    isMe: _b(j['isMe']),
    hue: _d(j['hue'], 210),
    pos: j['pos'] == null
        ? const GeoPoint(55.751244, 37.618423)
        : GeoPoint.fromJson(Map<String, dynamic>.from(j['pos'] as Map)),
    coverAsset: _s(j['coverAsset'], 'assets/photos/cover_05.jpg'),
    tags: _strList(j['tags']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'username': username,
    'bio': bio,
    'city': city,
    'bike': bike,
    'xp': xp,
    'followers': followers,
    'following': following,
    'isFollowing': isFollowing,
    'isFriend': isFriend,
    'online': online,
    'isMe': isMe,
    'hue': hue,
    'pos': pos.toJson(),
    'coverAsset': coverAsset,
    'tags': tags,
  };
}

extension on String {
  String get characters1 => isEmpty ? '' : substring(0, 1).toUpperCase();
}

class Post {
  Post({
    required this.id,
    required this.authorId,
    required this.text,
    this.imageAsset,
    this.placeName = '',
    required this.createdAt,
    this.likes = 0,
    this.liked = false,
    this.saved = false,
    this.tags = const [],
  });

  String id;
  String authorId;
  String text;
  String? imageAsset;
  String placeName;
  DateTime createdAt;
  int likes;
  bool liked;
  bool saved;
  List<String> tags;

  factory Post.fromJson(Map<String, dynamic> j) => Post(
    id: _s(j['id']),
    authorId: _s(j['authorId']),
    text: _s(j['text']),
    imageAsset: j['imageAsset'] as String?,
    placeName: _s(j['placeName']),
    createdAt: _dt(j['createdAt']),
    likes: _i(j['likes']),
    liked: _b(j['liked']),
    saved: _b(j['saved']),
    tags: _strList(j['tags']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'text': text,
    'imageAsset': imageAsset,
    'placeName': placeName,
    'createdAt': _iso(createdAt),
    'likes': likes,
    'liked': liked,
    'saved': saved,
    'tags': tags,
  };
}

class Comment {
  Comment({
    required this.id,
    required this.postId,
    required this.authorId,
    required this.text,
    required this.createdAt,
  });

  String id;
  String postId;
  String authorId;
  String text;
  DateTime createdAt;

  factory Comment.fromJson(Map<String, dynamic> j) => Comment(
    id: _s(j['id']),
    postId: _s(j['postId']),
    authorId: _s(j['authorId']),
    text: _s(j['text']),
    createdAt: _dt(j['createdAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'postId': postId,
    'authorId': authorId,
    'text': text,
    'createdAt': _iso(createdAt),
  };
}

class Trip {
  Trip({
    required this.id,
    required this.title,
    required this.startedAt,
    required this.distanceKm,
    required this.durationSec,
    this.avgSpeedKmh = 0,
    this.maxSpeedKmh = 0,
    this.points = const [],
    this.coverAsset = 'assets/photos/cover_09.jpg',
    this.xpEarned = 0,
    this.note = '',
  });

  String id;
  String title;
  DateTime startedAt;
  double distanceKm;
  int durationSec;
  double avgSpeedKmh;
  double maxSpeedKmh;
  List<GeoPoint> points;
  String coverAsset;
  int xpEarned;
  String note;

  factory Trip.fromJson(Map<String, dynamic> j) => Trip(
    id: _s(j['id']),
    title: _s(j['title']),
    startedAt: _dt(j['startedAt']),
    distanceKm: _d(j['distanceKm']),
    durationSec: _i(j['durationSec']),
    avgSpeedKmh: _d(j['avgSpeedKmh']),
    maxSpeedKmh: _d(j['maxSpeedKmh']),
    points: _geoList(j['points']),
    coverAsset: _s(j['coverAsset'], 'assets/photos/cover_09.jpg'),
    xpEarned: _i(j['xpEarned']),
    note: _s(j['note']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'startedAt': _iso(startedAt),
    'distanceKm': distanceKm,
    'durationSec': durationSec,
    'avgSpeedKmh': avgSpeedKmh,
    'maxSpeedKmh': maxSpeedKmh,
    'points': points.map((p) => p.toJson()).toList(),
    'coverAsset': coverAsset,
    'xpEarned': xpEarned,
    'note': note,
  };
}

class RoutePlan {
  RoutePlan({
    required this.id,
    required this.title,
    this.description = '',
    required this.authorId,
    required this.distanceKm,
    required this.durationMin,
    this.difficulty = 'medium',
    this.points = const [],
    this.tags = const [],
    this.coverAsset = 'assets/photos/cover_01.jpg',
    this.isPublic = true,
    this.saved = false,
    this.isMine = false,
    required this.createdAt,
  });

  String id;
  String title;
  String description;
  String authorId;
  double distanceKm;
  int durationMin;
  String difficulty;
  List<GeoPoint> points;
  List<String> tags;
  String coverAsset;
  bool isPublic;
  bool saved;
  bool isMine;
  DateTime createdAt;

  factory RoutePlan.fromJson(Map<String, dynamic> j) => RoutePlan(
    id: _s(j['id']),
    title: _s(j['title']),
    description: _s(j['description']),
    authorId: _s(j['authorId']),
    distanceKm: _d(j['distanceKm']),
    durationMin: _i(j['durationMin']),
    difficulty: _s(j['difficulty'], 'medium'),
    points: _geoList(j['points']),
    tags: _strList(j['tags']),
    coverAsset: _s(j['coverAsset'], 'assets/photos/cover_01.jpg'),
    isPublic: _b(j['isPublic'], true),
    saved: _b(j['saved']),
    isMine: _b(j['isMine']),
    createdAt: _dt(j['createdAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'authorId': authorId,
    'distanceKm': distanceKm,
    'durationMin': durationMin,
    'difficulty': difficulty,
    'points': points.map((p) => p.toJson()).toList(),
    'tags': tags,
    'coverAsset': coverAsset,
    'isPublic': isPublic,
    'saved': saved,
    'isMine': isMine,
    'createdAt': _iso(createdAt),
  };
}

class Place {
  Place({
    required this.id,
    required this.name,
    required this.category,
    this.description = '',
    required this.pos,
    this.rating = 0,
    this.photoAsset = 'assets/photos/cover_11.jpg',
    this.address = '',
    this.openingHours = '',
    this.phone = '',
    this.website = '',
    this.cuisine = '',
    this.note = '',
  });

  String id;
  String name;
  String category;
  String description;
  GeoPoint pos;

  /// 0 means "no rating" — TWIND does not invent ratings for OSM places.
  double rating;
  String photoAsset;
  String address;
  String openingHours;
  String phone;
  String website;
  String cuisine;
  String note;

  factory Place.fromJson(Map<String, dynamic> j) => Place(
    id: _s(j['id']),
    name: _s(j['name']),
    category: _s(j['category'], 'place'),
    description: _s(j['description']),
    pos: GeoPoint.fromJson(Map<String, dynamic>.from(j['pos'] as Map)),
    rating: _d(j['rating']),
    photoAsset: _s(j['photoAsset'], 'assets/photos/cover_11.jpg'),
    address: _s(j['address']),
    openingHours: _s(j['openingHours']),
    phone: _s(j['phone']),
    website: _s(j['website']),
    cuisine: _s(j['cuisine']),
    note: _s(j['note']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'description': description,
    'pos': pos.toJson(),
    'rating': rating,
    'photoAsset': photoAsset,
    'address': address,
    'openingHours': openingHours,
    'phone': phone,
    'website': website,
    'cuisine': cuisine,
    'note': note,
  };
}

class Club {
  Club({
    required this.id,
    required this.name,
    this.description = '',
    this.city = '',
    this.members = 0,
    this.coverAsset = 'assets/photos/cover_08.jpg',
    this.tags = const [],
    this.joined = false,
    this.chatId,
    this.foundedLabel = '',
  });

  String id;
  String name;
  String description;
  String city;
  int members;
  String coverAsset;
  List<String> tags;
  bool joined;
  String? chatId;
  String foundedLabel;

  factory Club.fromJson(Map<String, dynamic> j) => Club(
    id: _s(j['id']),
    name: _s(j['name']),
    description: _s(j['description']),
    city: _s(j['city']),
    members: _i(j['members']),
    coverAsset: _s(j['coverAsset'], 'assets/photos/cover_08.jpg'),
    tags: _strList(j['tags']),
    joined: _b(j['joined']),
    chatId: j['chatId'] as String?,
    foundedLabel: _s(j['foundedLabel']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'city': city,
    'members': members,
    'coverAsset': coverAsset,
    'tags': tags,
    'joined': joined,
    'chatId': chatId,
    'foundedLabel': foundedLabel,
  };
}

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.authorId,
    required this.text,
    required this.time,
  });

  String id;
  String authorId;
  String text;
  DateTime time;

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: _s(j['id']),
    authorId: _s(j['authorId']),
    text: _s(j['text']),
    time: _dt(j['time']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'text': text,
    'time': _iso(time),
  };
}

class Chat {
  Chat({
    required this.id,
    required this.title,
    this.isGroup = false,
    this.clubId,
    List<String>? memberIds,
    List<ChatMessage>? messages,
    this.unread = 0,
    this.avatarHue = 200,
  }) : memberIds = memberIds ?? [],
       messages = messages ?? [];

  String id;
  String title;
  bool isGroup;
  String? clubId;
  List<String> memberIds;
  List<ChatMessage> messages;
  int unread;
  double avatarHue;

  ChatMessage? get lastMessage => messages.isEmpty ? null : messages.last;

  factory Chat.fromJson(Map<String, dynamic> j) => Chat(
    id: _s(j['id']),
    title: _s(j['title']),
    isGroup: _b(j['isGroup']),
    clubId: j['clubId'] as String?,
    memberIds: _strList(j['memberIds']),
    messages: (j['messages'] as List? ?? const [])
        .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    unread: _i(j['unread']),
    avatarHue: _d(j['avatarHue'], 200),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'isGroup': isGroup,
    'clubId': clubId,
    'memberIds': memberIds,
    'messages': messages.map((m) => m.toJson()).toList(),
    'unread': unread,
    'avatarHue': avatarHue,
  };
}

class VoiceRoom {
  VoiceRoom({
    required this.id,
    required this.title,
    this.topic = '',
    this.clubId,
    required this.hostId,
    List<String>? participantIds,
    this.listeners = 0,
    this.isLive = false,
    this.coverAsset = 'assets/photos/cover_02.jpg',
  }) : participantIds = participantIds ?? [];

  String id;
  String title;
  String topic;
  String? clubId;
  String hostId;
  List<String> participantIds;
  int listeners;
  bool isLive;
  String coverAsset;

  factory VoiceRoom.fromJson(Map<String, dynamic> j) => VoiceRoom(
    id: _s(j['id']),
    title: _s(j['title']),
    topic: _s(j['topic']),
    clubId: j['clubId'] as String?,
    hostId: _s(j['hostId']),
    participantIds: _strList(j['participantIds']),
    listeners: _i(j['listeners']),
    isLive: _b(j['isLive']),
    coverAsset: _s(j['coverAsset'], 'assets/photos/cover_02.jpg'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'topic': topic,
    'clubId': clubId,
    'hostId': hostId,
    'participantIds': participantIds,
    'listeners': listeners,
    'isLive': isLive,
    'coverAsset': coverAsset,
  };
}

class Quest {
  Quest({
    required this.id,
    required this.title,
    this.description = '',
    required this.type,
    required this.xp,
    this.progress = 0,
    required this.target,
    this.claimed = false,
    this.iconKey = 'flag',
    this.pos,
    this.radiusM = 300,
  });

  String id;
  String title;
  String description;
  String type; // daily | team | photo
  int xp;
  int progress;
  int target;
  bool claimed;
  String iconKey;
  GeoPoint? pos;
  double radiusM;

  bool get isDone => progress >= target;

  factory Quest.fromJson(Map<String, dynamic> j) => Quest(
    id: _s(j['id']),
    title: _s(j['title']),
    description: _s(j['description']),
    type: _s(j['type'], 'daily'),
    xp: _i(j['xp']),
    progress: _i(j['progress']),
    target: _i(j['target'], 1),
    claimed: _b(j['claimed']),
    iconKey: _s(j['iconKey'], 'flag'),
    pos: j['pos'] == null
        ? null
        : GeoPoint.fromJson(Map<String, dynamic>.from(j['pos'] as Map)),
    radiusM: _d(j['radiusM'], 300),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'type': type,
    'xp': xp,
    'progress': progress,
    'target': target,
    'claimed': claimed,
    'iconKey': iconKey,
    'pos': pos?.toJson(),
    'radiusM': radiusM,
  };
}

class Achievement {
  Achievement({
    required this.id,
    required this.title,
    this.description = '',
    required this.iconKey,
    required this.target,
    this.progress = 0,
    this.xp = 0,
  });

  String id;
  String title;
  String description;
  String iconKey;
  int target;
  int progress;
  int xp;

  bool get unlocked => progress >= target;

  factory Achievement.fromJson(Map<String, dynamic> j) => Achievement(
    id: _s(j['id']),
    title: _s(j['title']),
    description: _s(j['description']),
    iconKey: _s(j['iconKey'], 'star'),
    target: _i(j['target'], 1),
    progress: _i(j['progress']),
    xp: _i(j['xp']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'iconKey': iconKey,
    'target': target,
    'progress': progress,
    'xp': xp,
  };
}

class Bike {
  Bike({
    required this.id,
    required this.name,
    this.brand = '',
    this.model = '',
    this.year = 2020,
    this.mileageKm = 0,
    this.plate = '',
    this.colorValue = 0xFFFF5B20,
    this.coverAsset = 'assets/photos/cover_09.jpg',
    this.notes = '',
    required this.addedAt,
  });

  String id;
  String name;
  String brand;
  String model;
  int year;
  int mileageKm;
  String plate;
  int colorValue;
  String coverAsset;
  String notes;
  DateTime addedAt;

  factory Bike.fromJson(Map<String, dynamic> j) => Bike(
    id: _s(j['id']),
    name: _s(j['name']),
    brand: _s(j['brand']),
    model: _s(j['model']),
    year: _i(j['year'], 2020),
    mileageKm: _i(j['mileageKm']),
    plate: _s(j['plate']),
    colorValue: _i(j['colorValue'], 0xFFFF5B20),
    coverAsset: _s(j['coverAsset'], 'assets/photos/cover_09.jpg'),
    notes: _s(j['notes']),
    addedAt: _dt(j['addedAt']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'model': model,
    'year': year,
    'mileageKm': mileageKm,
    'plate': plate,
    'colorValue': colorValue,
    'coverAsset': coverAsset,
    'notes': notes,
    'addedAt': _iso(addedAt),
  };
}

class MaintenanceItem {
  MaintenanceItem({
    required this.id,
    required this.bikeId,
    required this.title,
    this.note = '',
    this.dueKm,
    this.dueDate,
    this.done = false,
  });

  String id;
  String bikeId;
  String title;
  String note;
  int? dueKm;
  DateTime? dueDate;
  bool done;

  factory MaintenanceItem.fromJson(Map<String, dynamic> j) => MaintenanceItem(
    id: _s(j['id']),
    bikeId: _s(j['bikeId']),
    title: _s(j['title']),
    note: _s(j['note']),
    dueKm: j['dueKm'] == null ? null : _i(j['dueKm']),
    dueDate: j['dueDate'] == null
        ? null
        : DateTime.parse(j['dueDate'] as String),
    done: _b(j['done']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'bikeId': bikeId,
    'title': title,
    'note': note,
    'dueKm': dueKm,
    'dueDate': dueDate?.toIso8601String(),
    'done': done,
  };
}

class HelpRequest {
  HelpRequest({
    required this.id,
    required this.authorId,
    required this.title,
    this.description = '',
    required this.category,
    required this.pos,
    this.placeName = '',
    this.status = 'open',
    required this.createdAt,
    this.responders = 0,
    this.respondedByMe = false,
  });

  String id;
  String authorId;
  String title;
  String description;
  String category;
  GeoPoint pos;
  String placeName;
  String status; // open | onway | resolved
  DateTime createdAt;
  int responders;
  bool respondedByMe;

  bool get isResolved => status == 'resolved';

  factory HelpRequest.fromJson(Map<String, dynamic> j) => HelpRequest(
    id: _s(j['id']),
    authorId: _s(j['authorId']),
    title: _s(j['title']),
    description: _s(j['description']),
    category: _s(j['category'], 'other'),
    pos: GeoPoint.fromJson(Map<String, dynamic>.from(j['pos'] as Map)),
    placeName: _s(j['placeName']),
    status: _s(j['status'], 'open'),
    createdAt: _dt(j['createdAt']),
    responders: _i(j['responders']),
    respondedByMe: _b(j['respondedByMe']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'authorId': authorId,
    'title': title,
    'description': description,
    'category': category,
    'pos': pos.toJson(),
    'placeName': placeName,
    'status': status,
    'createdAt': _iso(createdAt),
    'responders': responders,
    'respondedByMe': respondedByMe,
  };
}

class Meet {
  Meet({
    required this.id,
    required this.hostId,
    required this.title,
    required this.placeName,
    required this.pos,
    required this.startsAt,
    this.description = '',
    this.seats = 6,
    List<String>? joinedIds,
    List<String>? tags,
    this.clubId,
  }) : joinedIds = joinedIds ?? [],
       tags = tags ?? [];

  String id;
  String hostId;
  String title;
  String placeName;
  GeoPoint pos;
  DateTime startsAt;
  String description;
  int seats;
  List<String> joinedIds;
  List<String> tags;
  String? clubId;

  int get freeSeats => (seats - joinedIds.length).clamp(0, 999);

  factory Meet.fromJson(Map<String, dynamic> j) => Meet(
    id: _s(j['id']),
    hostId: _s(j['hostId']),
    title: _s(j['title']),
    placeName: _s(j['placeName']),
    pos: GeoPoint.fromJson(Map<String, dynamic>.from(j['pos'] as Map)),
    startsAt: _dt(j['startsAt']),
    description: _s(j['description']),
    seats: _i(j['seats'], 6),
    joinedIds: _strList(j['joinedIds']),
    tags: _strList(j['tags']),
    clubId: j['clubId'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'hostId': hostId,
    'title': title,
    'placeName': placeName,
    'pos': pos.toJson(),
    'startsAt': _iso(startsAt),
    'description': description,
    'seats': seats,
    'joinedIds': joinedIds,
    'tags': tags,
    'clubId': clubId,
  };
}

class AppNotification {
  AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.kind,
    required this.time,
    this.read = false,
  });

  String id;
  String title;
  String body;
  String kind; // like | comment | follow | quest | garage | help | system
  DateTime time;
  bool read;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: _s(j['id']),
    title: _s(j['title']),
    body: _s(j['body']),
    kind: _s(j['kind'], 'system'),
    time: _dt(j['time']),
    read: _b(j['read']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'kind': kind,
    'time': _iso(time),
    'read': read,
  };
}

class Report {
  Report({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.reason,
    this.comment = '',
    required this.createdAt,
    this.status = 'local_pending',
  });

  String id;
  String targetType;
  String targetId;
  String reason;
  String comment;
  DateTime createdAt;
  String status;

  factory Report.fromJson(Map<String, dynamic> j) => Report(
    id: _s(j['id']),
    targetType: _s(j['targetType']),
    targetId: _s(j['targetId']),
    reason: _s(j['reason']),
    comment: _s(j['comment']),
    createdAt: _dt(j['createdAt']),
    status: _s(j['status'], 'local_pending'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'targetType': targetType,
    'targetId': targetId,
    'reason': reason,
    'comment': comment,
    'createdAt': _iso(createdAt),
    'status': status,
  };
}

class Settings {
  Settings({
    this.onboarded = false,
    this.currentUserId,
    this.language = 'ru',
    this.showOnMap = false,
    this.shareWithFriends = false,
    this.nearbyEnabled = true,
    this.pushEnabled = true,
    this.hideHomeRadiusM = 1000,
    this.home,
    this.homeLabel = '',
    this.accountEmail = '',
    this.passwordHash = '',
    this.passwordSalt = '',
    this.mapTheme = 'dark',
    this.mapMarker = 'arrow',
    this.glowColor = 'orange',
    this.glowStrength = 0.5,
    this.glassOpacity = 0.85,
    this.reduceEffects = false,
    this.backgroundTone = 'black',
  });

  bool onboarded;
  String? currentUserId;
  String language;
  bool showOnMap;
  bool shareWithFriends;
  bool nearbyEnabled;
  bool pushEnabled;
  double hideHomeRadiusM;
  GeoPoint? home;
  String homeLabel;
  String accountEmail;
  String passwordHash;
  String passwordSalt;
  String mapTheme;
  String mapMarker;
  String glowColor;
  double glowStrength;
  double glassOpacity;
  bool reduceEffects;
  String backgroundTone;

  bool get hasHome => home != null;
  bool get hasAccount => accountEmail.isNotEmpty && passwordHash.isNotEmpty;

  factory Settings.fromJson(Map<String, dynamic> j) => Settings(
    onboarded: _b(j['onboarded']),
    currentUserId: j['currentUserId'] as String?,
    language: _s(j['language'], 'ru'),
    showOnMap: _b(j['showOnMap']),
    shareWithFriends: _b(j['shareWithFriends']),
    nearbyEnabled: _b(j['nearbyEnabled'], true),
    pushEnabled: _b(j['pushEnabled'], true),
    hideHomeRadiusM: _d(j['hideHomeRadiusM'], 1000),
    home: j['home'] == null
        ? null
        : GeoPoint.fromJson(Map<String, dynamic>.from(j['home'] as Map)),
    homeLabel: _s(j['homeLabel']),
    accountEmail: _s(j['accountEmail']),
    passwordHash: _s(j['passwordHash']),
    passwordSalt: _s(j['passwordSalt']),
    mapTheme: _s(j['mapTheme'], 'dark') == 'light' ? 'light' : 'dark',
    mapMarker: const {'arrow', 'sport', 'tour', 'enduro', 'cruiser', 'naked'}
            .contains(_s(j['mapMarker'], 'arrow'))
        ? _s(j['mapMarker'], 'arrow')
        : 'arrow',
    glowColor: const {'orange', 'green', 'blue', 'purple'}.contains(_s(j['glowColor'])) ? _s(j['glowColor']) : 'orange',
    glowStrength: _d(j['glowStrength'], 0.5).clamp(0, 1),
    glassOpacity: _d(j['glassOpacity'], 0.85).clamp(0.65, 1),
    reduceEffects: _b(j['reduceEffects']),
    backgroundTone: _s(j['backgroundTone']) == 'graphite' ? 'graphite' : 'black',
  );

  Map<String, dynamic> toJson() => {
    'onboarded': onboarded,
    'currentUserId': currentUserId,
    'language': language,
    'showOnMap': showOnMap,
    'shareWithFriends': shareWithFriends,
    'nearbyEnabled': nearbyEnabled,
    'pushEnabled': pushEnabled,
    'hideHomeRadiusM': hideHomeRadiusM,
    'home': home?.toJson(),
    'homeLabel': homeLabel,
    'accountEmail': accountEmail,
    'passwordHash': passwordHash,
    'passwordSalt': passwordSalt,
    'mapTheme': mapTheme,
    'mapMarker': mapMarker,
    'glowColor': glowColor,
    'glowStrength': glowStrength,
    'glassOpacity': glassOpacity,
    'reduceEffects': reduceEffects,
    'backgroundTone': backgroundTone,
  };
}

/// Immutable-style snapshot: collections are mutated in place, [rev] triggers rebuilds.
class AppState {
  AppState({
    this.rev = 0,
    required this.settings,
    required this.riders,
    required this.posts,
    required this.comments,
    required this.routes,
    required this.places,
    required this.trips,
    required this.clubs,
    required this.chats,
    required this.rooms,
    required this.quests,
    required this.achievements,
    required this.bikes,
    required this.maintenance,
    required this.helpRequests,
    required this.meets,
    required this.notifications,
    required this.reports,
    this.activeRouteId,
  });

  int rev;
  Settings settings;
  List<Rider> riders;
  List<Post> posts;
  List<Comment> comments;
  List<RoutePlan> routes;
  List<Place> places;
  List<Trip> trips;
  List<Club> clubs;
  List<Chat> chats;
  List<VoiceRoom> rooms;
  List<Quest> quests;
  List<Achievement> achievements;
  List<Bike> bikes;
  List<MaintenanceItem> maintenance;
  List<HelpRequest> helpRequests;
  List<Meet> meets;
  List<AppNotification> notifications;
  List<Report> reports;
  String? activeRouteId;

  AppState next() => AppState(
    rev: rev + 1,
    settings: settings,
    riders: riders,
    posts: posts,
    comments: comments,
    routes: routes,
    places: places,
    trips: trips,
    clubs: clubs,
    chats: chats,
    rooms: rooms,
    quests: quests,
    achievements: achievements,
    bikes: bikes,
    maintenance: maintenance,
    helpRequests: helpRequests,
    meets: meets,
    notifications: notifications,
    reports: reports,
    activeRouteId: activeRouteId,
  );

  Rider? riderById(String? id) {
    if (id == null) return null;
    for (final r in riders) {
      if (r.id == id) return r;
    }
    return null;
  }

  Rider get me => riders.firstWhere((r) => r.isMe, orElse: () => riders.first);

  Post? postById(String id) {
    for (final p in posts) {
      if (p.id == id) return p;
    }
    return null;
  }

  List<Comment> commentsFor(String postId) =>
      comments.where((c) => c.postId == postId).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  Place? placeById(String id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  RoutePlan? routeById(String? id) {
    if (id == null) return null;
    for (final r in routes) {
      if (r.id == id) return r;
    }
    return null;
  }

  int get unreadChats => chats.fold(0, (sum, c) => sum + c.unread);
  int get unreadNotifications => notifications.where((n) => !n.read).length;
}

bool sameList(List<String> a, List<String> b) => _listEq(a, b);
