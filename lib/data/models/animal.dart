import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/converters.dart';

enum AnimalSpecies { dog, cat, other }

enum AnimalSize { small, medium, large }

enum AnimalStatus { available, reserved, adopted }

class Animal {
  const Animal({
    required this.id,
    required this.organizationId,
    required this.organizationName,
    required this.name,
    required this.species,
    this.breed = '',
    required this.ageMonths,
    required this.size,
    this.gender = '',
    this.description = '',
    this.imageUrls = const [],
    this.status = AnimalStatus.available,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String organizationId;
  final String organizationName; // desnormalizado para o feed
  final String name;
  final AnimalSpecies species;
  final String breed;
  final int ageMonths;
  final AnimalSize size;
  final String gender;
  final String description;
  final List<String> imageUrls;
  final AnimalStatus status;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Animal.fromMap(String id, Map<String, dynamic> map) => Animal(
        id: id,
        organizationId: map['organizationId'] as String? ?? '',
        organizationName: map['organizationName'] as String? ?? '',
        name: map['name'] as String? ?? '',
        species: enumFromName(
            AnimalSpecies.values, map['species'], AnimalSpecies.other),
        breed: map['breed'] as String? ?? '',
        ageMonths: (map['ageMonths'] as num?)?.toInt() ?? 0,
        size: enumFromName(AnimalSize.values, map['size'], AnimalSize.medium),
        gender: map['gender'] as String? ?? '',
        description: map['description'] as String? ?? '',
        imageUrls: List<String>.from(map['imageUrls'] as List? ?? const []),
        status: enumFromName(
            AnimalStatus.values, map['status'], AnimalStatus.available),
        createdAt: dateFromTimestamp(map['createdAt']),
        updatedAt: dateFromTimestamp(map['updatedAt']),
      );

  factory Animal.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Animal.fromMap(doc.id, doc.data() ?? {});

  Map<String, dynamic> toMap() => {
        'organizationId': organizationId,
        'organizationName': organizationName,
        'name': name,
        'species': species.name,
        'breed': breed,
        'ageMonths': ageMonths,
        'size': size.name,
        'gender': gender,
        'description': description,
        'imageUrls': imageUrls,
        'status': status.name,
        'createdAt': createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(createdAt!),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
