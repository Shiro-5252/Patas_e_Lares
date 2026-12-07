import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/utils/pagination.dart';
import '../models/animal.dart';
import '../models/animal_page.dart';
import 'image_repository.dart';

class AnimalRepository {
  AnimalRepository({FirebaseFirestore? firestore, ImageRepository? images})
      : _db = firestore ?? FirebaseFirestore.instance,
        _imagesOverride = images;

  final FirebaseFirestore _db;
  final ImageRepository? _imagesOverride;

  ImageRepository get _images => _imagesOverride ?? ImageRepository();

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

  /// Animais à venda (disponíveis ou reservados), de uma organização ou de todas.
  Query<Map<String, dynamic>> _listedQuery({String? organizationId}) {
    Query<Map<String, dynamic>> query = _col;
    if (organizationId != null) {
      query = query.where('organizationId', isEqualTo: organizationId);
    }
    return query.where(
      'status',
      whereIn: [AnimalStatus.available.name, AnimalStatus.reserved.name],
    );
  }

  /// Uma página de animais, do mais recente para o mais antigo, em tempo real.
  /// Paginação com cursor: [after] é a data de criação do último animal da
  /// página anterior (null = primeira página). Só se lêem [pageSize] documentos.
  ///
  /// Exige índices compostos (ver `firestore.indexes.json`).
  Stream<AnimalPage> watchListedPage({
    String? organizationId,
    Timestamp? after,
    int pageSize = kPageSize,
  }) {
    var query = _listedQuery(organizationId: organizationId)
        .orderBy('createdAt', descending: true);
    if (after != null) query = query.startAfter([after]);

    return query.limit(pageSize).snapshots().map((snap) {
      final last = snap.docs.isEmpty ? null : snap.docs.last.data()['createdAt'];
      return AnimalPage(
        snap.docs.map(Animal.fromDoc).toList(),
        last is Timestamp ? last : null,
      );
    });
  }

  /// Quantos animais há à venda (para saber o número de páginas), sem os descarregar.
  Future<int> countListed({String? organizationId}) async {
    final snap = await _listedQuery(organizationId: organizationId).count().get();
    return snap.count ?? 0;
  }

  /// Quantos animais de uma organização têm um dado estado.
  Future<int> countByStatus(String organizationId, AnimalStatus status) async {
    final snap = await _col
        .where('organizationId', isEqualTo: organizationId)
        .where('status', isEqualTo: status.name)
        .count()
        .get();
    return snap.count ?? 0;
  }

  Future<String> create(Animal animal) async {
    final ref = await _col.add(animal.toMap());
    return ref.id;
  }

  Future<void> update(Animal animal) {
    // createdAt nunca se altera numa edição
    final data = animal.toMap()..remove('createdAt');
    return _col.doc(animal.id).update(data);
  }

  /// Guarda os URLs das fotografias (depois de carregadas para o Storage).
  Future<void> setImageUrls(String id, List<String> urls) => _col.doc(id).update({
        'imageUrls': urls,
        'updatedAt': FieldValue.serverTimestamp(),
      });

  /// Apaga primeiro as fotografias (as regras do Storage consultam o animal)
  /// e só depois o documento.
  Future<void> delete(String id) async {
    try {
      await _images.deleteAnimalPhotos(id);
    } catch (_) {
      // Se falhar, o animal é apagado na mesma.
    }
    await _col.doc(id).delete();
  }
}
