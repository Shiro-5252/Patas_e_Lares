import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/animal.dart';

class AnimalRepository {
  AnimalRepository({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('animals');

  /// Animais mais recentes, em tempo real. A pesquisa e os filtros são feitos
  /// no cliente (o Firestore não tem pesquisa de texto), por isso limitamos o
  /// número de documentos lidos.
  Stream<List<Animal>> watchAnimals({int limit = 100}) => _col
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snap) => snap.docs.map(Animal.fromDoc).toList());

  Stream<Animal?> watchAnimal(String id) => _col
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? Animal.fromDoc(doc) : null);

  /// Animais de uma organização (para o perfil público). Sem orderBy para não
  /// precisar de índice composto; a ordenação é feita no cliente.
  Stream<List<Animal>> watchByOrganization(String organizationId) => _col
      .where('organizationId', isEqualTo: organizationId)
      .snapshots()
      .map((snap) => snap.docs.map(Animal.fromDoc).toList());

  Future<String> create(Animal animal) async {
    final ref = await _col.add(animal.toMap());
    return ref.id;
  }

  Future<void> update(Animal animal) {
    // createdAt nunca se altera numa edição
    final data = animal.toMap()..remove('createdAt');
    return _col.doc(animal.id).update(data);
  }

  Future<void> delete(String id) => _col.doc(id).delete();
}
