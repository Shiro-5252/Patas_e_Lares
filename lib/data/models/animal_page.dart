import 'package:cloud_firestore/cloud_firestore.dart';

import 'animal.dart';

/// Uma página de animais e o cursor (data de criação do último) para pedir a seguinte.
class AnimalPage {
  const AnimalPage(this.animals, this.lastCreatedAt);

  final List<Animal> animals;
  final Timestamp? lastCreatedAt;

  bool get isEmpty => animals.isEmpty;
}
