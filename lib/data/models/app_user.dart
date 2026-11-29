import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/converters.dart';
import 'weekly_schedule.dart';

enum UserRole {
  adopter,
  organization,
  admin;

  static UserRole fromString(Object? value) =>
      enumFromName(UserRole.values, value, UserRole.adopter);
}

class AppUser {
  const AppUser({
    required this.uid,
    required this.role,
    required this.name,
    required this.email,
    this.phone = '',
    this.bio = '',
    this.photoUrl,
    this.address = '',
    this.openingHours = '',
    this.schedule = const WeeklySchedule(),
    this.location,
    this.isBlocked = false,
    this.fcmToken,
    this.favoriteAnimalIds = const [],
    this.createdAt,
  });

  final String uid;
  final UserRole role;
  final String name;
  final String email;
  final String phone;
  final String bio;
  final String? photoUrl;
  final String address;

  /// Texto livre antigo do horário (contas criadas antes do horário por dia).
  final String openingHours;

  /// Horário de atendimento por dia da semana (organizações).
  final WeeklySchedule schedule;

  final GeoPoint? location;
  final bool isBlocked;
  final String? fcmToken;
  final List<String> favoriteAnimalIds;
  final DateTime? createdAt;

  /// Horário pronto a mostrar: uma linha por conjunto de dias.
  String get openingHoursDisplay =>
      schedule.isEmpty ? openingHours : schedule.summaryLines().join('\n');

  factory AppUser.fromMap(String uid, Map<String, dynamic> map) {
    // `openingHours` é um mapa (novo) ou texto (formato antigo)
    final hours = map['openingHours'];
    return AppUser(
      uid: uid,
      role: UserRole.fromString(map['role']),
      name: map['name'] as String? ?? '',
      email: map['email'] as String? ?? '',
      phone: map['phone'] as String? ?? '',
      bio: map['bio'] as String? ?? '',
      photoUrl: map['photoUrl'] as String?,
      address: map['address'] as String? ?? '',
      openingHours: hours is String ? hours : '',
      schedule: hours is Map ? WeeklySchedule.fromMap(hours) : const WeeklySchedule(),
      location: map['location'] as GeoPoint?,
      isBlocked: map['isBlocked'] as bool? ?? false,
      fcmToken: map['fcmToken'] as String?,
      favoriteAnimalIds:
          List<String>.from(map['favoriteAnimalIds'] as List? ?? const []),
      createdAt: dateFromTimestamp(map['createdAt']),
    );
  }

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AppUser.fromMap(doc.id, doc.data() ?? {});

  Map<String, dynamic> toMap() => {
        'role': role.name,
        'name': name,
        'email': email,
        'phone': phone,
        'bio': bio,
        'photoUrl': photoUrl,
        'address': address,
        'openingHours': schedule.isEmpty ? openingHours : schedule.toMap(),
        'location': location,
        'isBlocked': isBlocked,
        'fcmToken': fcmToken,
        'favoriteAnimalIds': favoriteAnimalIds,
        'createdAt': createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(createdAt!),
      };
}
